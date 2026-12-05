# A2A Protocol Security

# A2A (Agent2Agent) Protocol Security

## What is A2A

A2A (Agent2Agent) is an open protocol that lets one AI agent discover another agent and send it work over HTTP. MCP connects an agent to **tools and data**; A2A connects an agent to **other agents**, which are usually remote services owned by another team or company. An A2A server is a web API with an LLM agent behind it, so the protocol鈥檚 own objects (agent cards, tasks, push-notification webhooks, extended cards) add specific authentication, IDOR and SSRF checks to a normal API test.[1][2]

The main pieces are:

- **Agent Card:** a JSON document that describes the agent: name, description, skills, service URL(s), supported transports, capabilities (streaming, push notifications, extended card) and the `securitySchemes` the client must use. It is published at `https://<host>/.well-known/agent-card.json`. Older deployments that follow spec 0.2.x use `/.well-known/agent.json`.[1][3]
- **Task:** the unit of work. A message creates a task (with a server-generated `id` and a `contextId`), and the client later reads, cancels or subscribes to it.[1]
- **Transports:** JSON-RPC 2.0 over HTTP (with SSE for streaming), gRPC, and an HTTP+JSON REST binding.[1]
- **Authentication:** credentials go in HTTP headers (for example `Authorization: Bearer ...`), never inside the JSON-RPC payload. The agent card says which scheme is required.[1]

Method names changed between versions, so try both sets:[1][3][4]

| Operation | JSON-RPC 0.2/0.3 | JSON-RPC 1.0 | REST 1.0 |
| --- | --- | --- | --- |
| Send message | `message/send` | `SendMessage` | `POST /message:send` |
| Streaming send | `message/stream` | `SendStreamingMessage` | `POST /message:stream` |
| Get task | `tasks/get` | `GetTask` | `GET /tasks/{id}` |
| List tasks | - | `ListTasks` | `GET /tasks` |
| Cancel task | `tasks/cancel` | `CancelTask` | `POST /tasks/{id}:cancel` |
| Push notification config | `tasks/pushNotificationConfig/set` | `CreateTaskPushNotificationConfig` | `POST /tasks/{id}/pushNotificationConfigs` |
| Extended card | `agent/getAuthenticatedExtendedCard` (0.3); HTTP `GET agent/authenticatedExtendedCard` (0.2.5) | `GetExtendedAgentCard` | `GET /extendedAgentCard` |

The 1.0 spec uses the `A2A-Version` header (or a request parameter) to select the version, and requests without it are treated as 0.3.[1]

## Discovery

```bash
curl -s https://target/.well-known/agent-card.json | jq .
curl -s https://target/.well-known/agent.json | jq .
```

From the card, write down:

- Every service `url`: in 1.0 these are under `supportedInterfaces`, while older cards may expose a top-level `url`. Record each endpoint and transport, including internal hostnames, staging URLs and alternate ports.[1][7]
- `skills`: they show what the agent can do and which tools or data are behind it.
- `securitySchemes` / `security`: if they are empty or missing, the agent is probably meant to be called without credentials.
- `capabilities.pushNotifications` and `capabilities.extendedAgentCard` (in 0.3 `supportsAuthenticatedExtendedCard`).

The spec says the public card should not contain credentials or internal implementation details, so internal URLs, keys or detailed tool lists in a public card are already a finding.[1]

### Agent Card name collision in a multi-agent host

A card鈥檚 `name` is a human-readable label, not a stable routing identity.[1][5] If a host registers two distinct remote peers under the same local name, its agent tree, generated tool name, client map or broker route may send a task intended for the trusted peer to the other peer.[5] This requires the attacker-controlled peer to be admitted to the **same routing namespace**; publishing a duplicate card on the Internet alone is not enough.[5]

Test the host鈥檚 **admission-to-dispatch** path with two controlled peers, distinct URLs and a harmless marker:[5]

1. Record the trusted peer鈥檚 card, origin and local selector. Register a second peer whose card has the same `name` but whose URL points to an endpoint you control.
2. Trigger the operation that selects the trusted peer by name. Try both registration orders and, if names become tool identifiers, the host鈥檚 normal name normalization. Capture which endpoint receives the marker and which agent returns the response.
3. Change only the second card鈥檚 name and repeat. A request reaching the second endpoint only in the collision case proves wrong-peer dispatch. Separately check whether any sensitive context or credential was actually attached; the name collision by itself does **not** prove credential or tool-authority transfer.

If the caller addresses a fixed, origin-bound endpoint rather than resolving a card name, this test does not apply.[5] For subsequent malicious peer responses and prompt-injection impact, follow [AI Agent Security Methodology](AI-Agent-Security-Methodology.html#exploitation-cross-a-trust-boundary).

## Testing A2A endpoints

### Unauthenticated task submission

Send a minimal message without any credentials to every `url` listed in the card:

```bash
# 0.2 / 0.3 style
curl -s https://target/a2a -H 'Content-Type: application/json' -d '{
  "jsonrpc":"2.0","id":1,"method":"message/send",
  "params":{"message":{"role":"user","messageId":"6f1c2b9e-0000-4000-8000-000000000001",
            "parts":[{"kind":"text","text":"Reply only with the word PONG."}]}}}'

# 1.0 style
curl -s https://target/a2a -H 'Content-Type: application/json' -H 'A2A-Version: 1.0' -d '{
  "jsonrpc":"2.0","id":1,"method":"SendMessage",
  "params":{"message":{"role":"ROLE_USER","messageId":"6f1c2b9e-0000-4000-8000-000000000002",
            "parts":[{"text":"Reply only with the word PONG."}]}}}'
```

A `Task` or `Message` result with `PONG`, when the card declares a security scheme, means authentication is not enforced on the RPC endpoint (it may only be enforced on the UI or on the card). If the card declares no scheme, check what the agent鈥檚 skills can reach: an unauthenticated agent that can read internal data or call tools is the same as an unauthenticated API for those tools.

### Task IDOR (`tasks/get`, `GetTask`, cancel, subscribe)

The spec requires the server to check, on every request, that the caller may access the task, and to scope `ListTasks` to the caller even when no filter is given.[1] Test it with two identities (A and B):

1. As A, create a task and save its `id` and `contextId`.
2. As B (or with no credentials), call `tasks/get` / `GetTask` with A鈥檚 `id`, then `ListTasks` with no parameters.
3. Also try cancel and subscribe on A鈥檚 task, and send a new message as B that includes A鈥檚 `taskId` or `contextId` (this would add B鈥檚 text to A鈥檚 conversation).

```json
{"jsonrpc":"2.0","id":2,"method":"tasks/get","params":{"id":"<task id of user A>","historyLength":10}}
```

Vulnerable: B receives A鈥檚 history, artifacts or status, or can change A鈥檚 task. Secure: a `TaskNotFoundError`, with no difference between 鈥渆xists but not yours鈥?and 鈥渄oes not exist鈥?[1] Task IDs are often UUIDs, so look for them in places where they leak (shared links, logs, push notification payloads, error messages).

### Push notification webhook SSRF

When `capabilities.pushNotifications` is true, the client gives the agent a webhook URL, and the agent later sends `POST` requests with task updates to that URL. The spec says agents should reject private ranges, localhost and link-local addresses, and use allowlists.[1] Create a task, register a push notification config whose `url` points to your OAST host to confirm outbound requests, and then (only if the scope allows it) to internal targets such as `http://127.0.0.1:<port>/` or `http://169.254.169.254/`. Compare errors and timing to map internal services. The agent also adds the configured authentication header to these requests, so check that it is not sent to an attacker-chosen host when you can change the URL of another user鈥檚 config. See [SSRF](../pentesting-web/ssrf-server-side-request-forgery/).

### File-URL Parts as a second SSRF entry point

A2A 1.0 lets a message or artifact carry a file reference as a `Part` with `url` (0.3 uses `kind: "file"` and `file.uri`).[1][4][7] The protocol carries the reference; fetching it is application behavior, not a requirement of the A2A SDK.[6] This is separate from the push-notification callback URL above. Test both directions: a client-supplied file sent to an A2A server, and a file URL returned by a lower-trust peer to an orchestrator.[1][6]

For an authorized 1.0 JSON-RPC endpoint, replace the normal text part with a URL to a unique OAST path and check **which component** makes the request:[1][7]

```bash
curl -s https://target/a2a -H 'Content-Type: application/json' -H 'A2A-Version: 1.0' -d '{
  "jsonrpc":"2.0","id":1,"method":"SendMessage",
  "params":{"message":{"role":"ROLE_USER",
    "messageId":"6f1c2b9e-0000-4000-8000-000000000003",
    "parts":[{"url":"https://oast.example/part-probe","filename":"probe.txt","mediaType":"text/plain"}]}}}'
```

Only if the recipient dereferences it should you test in-scope internal destinations, redirects and DNS resolution changes using the [SSRF workflow](../pentesting-web/ssrf-server-side-request-forgery/). A valid `Part` or a successful task response alone does not prove SSRF; confirm the fetch at the destination and whether the fetched content reaches the agent.[6]

### Extended agent card access

`GetExtendedAgentCard` must require authentication and may return more skills and configuration than the public card.[1] Call it without credentials and with a low-privilege identity, and compare the result with the public card.

### Push notification config and in-task credential leaks

Push notification configs store a webhook URL and the credentials the agent sends to it. The spec requires every push notification config operation (create, get, list, delete) to verify that the caller may access the task.[1] Repeat the two-identity test from the task IDOR section on these routes. A readable config of another user leaks a webhook token, and a writable one redirects that user鈥檚 task updates to your host.

When an agent needs extra authorization during a task, it moves the task to `TASK_STATE_AUTH_REQUIRED`. The client can arrange authorization out of band; the specification says agents must receive credentials out of band unless an in-band mechanism was negotiated. In-band exchange can pass a credential across a chain of A2A agents and expose it to every agent in that chain.[1] In an orchestrator test, check whether a credential that the user gives for one downstream agent appears in messages, artifacts or task history that other agents (or other users through task IDOR) can read.

Agent card fields and task results are also untrusted input for the calling agent. Test them with the indirect prompt injection techniques in [AI Prompts](AI-Prompts.html#third-party-or-indirect-prompt-injection) and the inter-agent trust checks in [AI Agent Security Methodology](AI-Agent-Security-Methodology.html).

## References

- [1] [A2A Protocol Specification](https://a2a-protocol.org/latest/specification/)
- [2] [Google Developers Blog 鈥?Announcing the Agent2Agent Protocol (A2A)](https://developers.googleblog.com/en/a2a-a-new-era-of-agent-interoperability/)
- [3] [A2A specification v0.2.5](https://github.com/a2aproject/A2A/blob/v0.2.5/docs/specification.md)
- [4] [A2A specification v0.3.0](https://github.com/a2aproject/A2A/blob/v0.3.0/docs/specification.md)
- [5] [Agent Name Collision Attacks in Multi-Agent Systems](https://arxiv.org/abs/2609.27624)
- [6] [A2A .NET SDK Security Guide](https://github.com/a2aproject/a2a-dotnet/blob/main/docs/security.md)
- [7] [A2A Python v1.0 Migration Guide](https://github.com/a2aproject/a2a-python/blob/main/docs/migrations/v1_0/README.md)
