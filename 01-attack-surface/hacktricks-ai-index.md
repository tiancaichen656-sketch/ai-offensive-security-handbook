# AI Security

# AI in Cybersecurity

## Main Machine Learning Algorithms

The best starting point to learn about AI is to understand how the main machine learning algorithms work. This will help you to understand how AI works, how to use it and how to attack it:

[AI Supervised Learning Algorithms](./AI-Supervised-Learning-Algorithms.html)

[AI Unsupervised Learning Algorithms](./AI-Unsupervised-Learning-Algorithms.html)

[AI Reinforcement Learning Algorithms](./AI-Reinforcement-Learning-Algorithms.html)

[AI Deep Learning (AI Security Methodology) / AI Deep Learning / AI Security Methodology](./AI-Deep-Learning.html)

### Model data preparation and evaluation

For dataset splits, classical metrics, and answer-side attacks on LLM-based grading, see [model data preparation and evaluation](AI-Model-Data-Preparation-and-Evaluation.html#attacking-llm-based-evaluation-with-answer-side-injection).

### LLMs Architecture

In the following page you will find the basics of each component to build a basic LLM using transformers:

[LLM Training](AI-llm-architecture/index.html)

## Model tools and platforms

For running, fine-tuning, serving, or trying models, use the [AI model tools and platforms guide](AI-Model-Tools-and-Platforms.html).

## AI Security

### LLM Gateway Trust Boundaries

For gateway security, see:

[LLM Gateway Trust Boundaries](AI-LLM-Gateway-Security.html)

### AI Agent Security Methodology

[AI Agent Security Methodology](AI-Agent-Security-Methodology.html)

### AI Risk Frameworks

Two useful starting frameworks for assessing AI-system risk are the OWASP Machine Learning Security Top 10 and Google鈥檚 Secure AI Framework (SAIF). They are complementary rather than an exhaustive list of AI risk frameworks.[1][2]

[AI Risk Frameworks](AI-Risk-Frameworks.html)

### Mechanistic-Interpretability-Guided Adversarial Attacks

[Mechanistic-Interpretability-Guided Adversarial Attacks](AI-Mechanistic-Interpretability-Adversarial-Attacks.html)

### Embedded browser trust boundaries

For desktop-assistant browser bridges, tab-address spoofing, and worker-context local-file reads, see [AI assistant embedded browser trust boundaries](AI-Embedded-Browser-Trust-Boundaries.html).

### AI Prompts Security

LLMs have made the use of AI explode in the last years, but they are not perfect and can be tricked by adversarial prompts. This is a very important topic to understand how to use AI safely and how to attack it:

[AI Prompts](AI-Prompts.html)

### AI Models RCE

It鈥檚 very common to developers and companies to run models downloaded from the Internet, however just loading a model might be enough to execute arbitrary code on the system. This is a very important topic to understand how to use AI safely and how to attack it:

[AI Models RCE](AI-Models-RCE.html)

For Keras `.keras`/HDF5 model-loading risks, Lambda layers, and post-fix gadget analysis, see [Keras model deserialization and gadget hunting](keras-model-deserialization-rce-and-gadget-hunting.html).

### AI-Assisted KYC Bypass

Generative video can be combined with virtual-camera injection and camera API manipulation to bypass weak KYC, age-verification, and biometric liveness workflows:

[KYC Bypass Using AI](KYC-Bypass-Using-AI.html)

### AI Model Context Protocol

MCP (Model Context Protocol) is an open protocol for connecting AI applications to tools and data sources. Because MCP servers can expose data and actions, assessments must include authorization, consent, tool-input validation, and trust-boundary review.[3]

[AI MCP Security](AI-MCP-Servers.html)

For using an MCP client to review intercepted web traffic, see [Burp MCP: LLM-assisted traffic review](../pentesting-web/burp-mcp.html); testing the MCP server itself remains in the MCP security chapter.

### AI Agent-to-Agent (A2A) Protocol

A2A lets agents discover each other through an agent card and send each other tasks over HTTP. Test agent cards, task authorization, push-notification webhooks and extended cards:

[A2A Protocol Security](AI-A2A-Protocol.html)

### Exposed Self-Hosted AI Services

Fingerprinting and testing exposed model runners, agent builders, ML demo UIs, compute clusters and vector databases that run without authentication:

[Exposed Self-Hosted AI Services](AI-Exposed-Self-Hosted-AI-Services.html)

### AI-Assisted Fuzzing & Automated Vulnerability Discovery

[Ai Assisted Fuzzing And Vulnerability Discovery](AI-Assisted-Fuzzing-and-Vulnerability-Discovery.html)

### AI-Assisted Source Review and Vulnerability Validation

For source/sink review, mobile entry-point taskflows, kernel pattern audits, and evidence-gated validation:

[AI-Assisted Source Review and Vulnerability Validation](AI-Assisted-Source-Review-and-Vulnerability-Validation.html)

### AI-Assisted Reverse Engineering

[Partial lifting, invariant MBA detection, environment-bound decoding, and automated-extractor validation](../reversing/reversing-tools-basic-methods/README.html#bypass-flattened-control-flow-with-a-narrow-execution-slice)

### Web Black-Box AI Pentester Bots

LLM-powered agents can automate long-running black-box web pentesting workflows when they are supported by observability, orchestration, authenticated session handling, and adversarial validation:

[Web Black-Box AI Pentester Bots](Web-Black-Box-AI-Pentester-Bots.html)

## References

- [1] [OWASP Machine Learning Security Top 10](https://owasp.org/www-project-machine-learning-security-top-10/)
- [2] [Google 鈥?Secure AI Framework (SAIF)](https://saif.google/)
- [3] [Model Context Protocol 鈥?Introduction](https://modelcontextprotocol.io/docs/getting-started/intro)
