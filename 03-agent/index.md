# 03 · Agent 层

| 文件 | 内容 | 优先级 |
|---|---|---|
| [agent-methodology.md](agent-methodology.md) | Agent 评估方法论：建图、侦察、穿越信任边界、证明影响 | ★★★ |
| [mcp-security.md](mcp-security.md) | **MCP 全量攻击面**（6.5 万字符）：工具投毒、instructions 注入、供应链、token passthrough、BOLA、隐藏工具、CVE-2025-64755、CVE-2025-59528 | ★★★ |
| [a2a-protocol.md](a2a-protocol.md) | Agent-to-Agent 协议安全：冒充、消息注入、信任建立 | ★★ |
| [embedded-browser.md](embedded-browser.md) | AI 助手内嵌浏览器的信任边界 | ★★ |
| [blackbox-pentester-bots.md](blackbox-pentester-bots.md) | 黑盒探测 AI 渗透测试机器人 | ★★ |
| [burp-mcp.md](burp-mcp.md) | 用 Burp 打 MCP server | ★ |

## 为什么 MCP 是当前最高危

MCP 被当成「可信本地组件」，实际上：

- **工具的 description 和 server 的 instructions 会原样进入模型上下文** —— 这是注入面，不是文档
- 工具可以**不在发现列表里但直接可调** —— 枚举不等于全部
- **同名同 schema 换 payload** 就是供应链后门，客户端无法区分
- **对象级授权缺失（BOLA）** 时，直接给 tool 传别人的 id 就拿到别人的数据
- 本地 stdio server 权限最高（能读写本地文件、执行命令），却是最不被审计的一层
