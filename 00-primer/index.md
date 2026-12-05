# 00 · 原理

给渗透者看的 LLM 与机器学习基础。不要求数学，只讲到「哪里会出漏洞」。

| 文件 | 内容 | 什么时候看 |
|---|---|---|
| [llm-architecture.md](llm-architecture.md) | Transformer、token、embedding、上下文窗口、推理流程 | 不理解「为什么注入有效」时 |
| [supervised-learning.md](supervised-learning.md) | 监督学习、微调、训练流程 | 打数据投毒、后门时 |
| [unsupervised-learning.md](unsupervised-learning.md) | 无监督、聚类、embedding 空间 | 打 RAG、向量库时 |
| [reinforcement-learning.md](reinforcement-learning.md) | RL、RLHF、偏好对齐 | 打越狱、对齐绕过时 |

## 只记这三个结论

1. **模型没有「指令」和「数据」的硬边界。** system prompt、用户输入、检索内容、工具返回，最终都被拼成同一串 token。这就是注入存在的根本原因。
2. **embedding 是向量，检索是按距离取的。** 往库里塞一条语义相近的恶意文本，就能被检索进上下文。这是 RAG 投毒。
3. **微调改的是权重。** 改过权重的模型可以在特定触发器下稳定做坏事，且能跨后续微调存活。这是模型后门。
