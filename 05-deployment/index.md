# 05 · 部署层

| 文件 | 内容 |
|---|---|
| [exposed-self-hosted.md](exposed-self-hosted.md) | **自托管 AI 服务暴露**：指纹、无鉴权推理、按设计执行代码的端点、ML demo UI 的 RPC、RAG 向量库 |
| [llm-gateway.md](llm-gateway.md) | LLM 网关：UI 路由≠授权、配置写入的连带效果、逐请求路由泄凭据、守卫注册绕过沙箱、管理透传打云元数据 |
| [model-tools-platforms.md](model-tools-platforms.md) | 模型工具与平台层的权限缺陷 |

## 高频命中

自托管推理服务默认 `0.0.0.0` + 无鉴权：

```
11434 Ollama   /api/tags  /api/generate
8000  vLLM     /v1/models /v1/chat/completions
8188  ComfyUI  /object_info /prompt
3000  Flowise  /api/v1/
6333  Qdrant   /collections
```

`/api/generate` 直接就能调推理；`/prompt` 直接就能跑任意工作流；
向量库 `/collections` 直接就能读全量语料。

这些不是「配置错误」，是**默认就没打算暴露在公网的设计**，所以常年在野外裸奔。
