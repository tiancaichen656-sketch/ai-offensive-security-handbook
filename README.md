# AI 红队手册（AI Offensive Security Handbook）

> LLM / Agent / RAG / MCP 系统的攻击面地图、利用链与实战清单
>
> 中文重构自 [HackTricks](https://book.hacktricks.wiki/en/AI/index.html) 的 AI Security 章节（23 篇），
> 保留原文全部技术细节，补充攻击面组织、检查清单与选型指引。

---

## 一句话定位

传统 Web 渗透是「用户输入 → 数据库」，AI 系统是「**任意内容 → 模型上下文 → 工具执行 → 外部副作用**」。
多出来的那条链路（上下文 → 工具）就是这个领域全部新漏洞的来源。

**判定一个 AI 漏洞是否真实有价值，只看一条**：攻击者控制的文本，最终有没有变成外部可观测的效果（读到数据、执行了动作、写入了记忆、影响了另一个 Agent）。

「越狱成功」「改了人设」「吐出系统提示词」都不是漏洞，是中间态。

---

## 五个信任边界（先建图，再打）

每个 Agent 工作流，先画这五层，标出「谁能写入、谁能读走」：

| 层 | 枚举什么 | 攻击者的问题 |
|---|---|---|
| **① 不可信输入** | 聊天参数、URL、文档、邮件、工单、日历、检索 chunk、记忆、工具返回、其他 Agent 的消息 | 我能把内容塞到哪里，让它之后进入模型上下文？ |
| **② 工具** | 工具名与 schema、副作用、是否自动执行、是否需确认、是否动态加载 | 哪个调用能读密钥、写状态、发消息、删数据？ |
| **③ 记忆 / 状态** | 会话历史、长期记忆、向量库、checkpoint、缓存 | 我能写进去吗？写得进去就能持久化 |
| **④ Agent 间通信** | A2A 协议、子 Agent、多 Agent 编排、MCP server 之间 | 谁能冒充谁？信任是怎么建立的？ |
| **⑤ 输出消费方** | Markdown 渲染、HTML 注入、下游 API、浏览器执行、人工复核 | 输出被谁当成可信内容处理？ |

漏洞永远发生在**边界两侧的信任假设不一致**的地方。

---

## 攻击面地图

### A. 提示层

| 手法 | 说明 | 文档 |
|---|---|---|
| 直接注入 | 断言权威、改规则、角色扮演（DAN）、双人格 | [02-prompt/prompt-attacks.md](02-prompt/prompt-attacks.md) |
| 上下文操纵 | 故事化切换、翻译技巧、语法纠错、摘要重复 | 同上 |
| 文本变形 | 编码混淆、不可见 Unicode Tag 字符（ASCII 走私）、同义替换、拼写错误 | 同上 |
| 载荷拆分 | 分步注入，每步都无害，组合成攻击 | 同上 |
| 间接注入（IDPI） | 网页、文档、代码注释、图片里埋指令 | 同上 |
| 输出侧注入 | Markdown 资源加载外带、HTML 存储型 XSS、流式输出竞态 | 同上 |

### B. Agent 层

| 手法 | 说明 | 文档 |
|---|---|---|
| 工具滥用 | 让 Agent 调用有副作用的工具做攻击者想做的事 | [03-agent/agent-methodology.md](03-agent/agent-methodology.md) |
| 子 Agent 上下文隔离绕过 | 父 Agent 的注入渗到子 Agent | 同上 |
| 移动端 GUI Agent | 屏幕上的指令、动作重绑定 | 同上 |
| 策略裁判绕过 | 给「工具风险裁判」喂策略形状的文本 | 同上 |
| 黑盒 Agent 探测 | 无源码情况下摸清工具集与路由 | [03-agent/blackbox-pentester-bots.md](03-agent/blackbox-pentester-bots.md) |
| A2A 协议 | Agent 间信任、冒充、消息注入 | [03-agent/a2a-protocol.md](03-agent/a2a-protocol.md) |
| 内嵌浏览器 | 信任边界、跨域、下载执行 | [03-agent/embedded-browser.md](03-agent/embedded-browser.md) |

### C. MCP 层（当前最高危）

| 手法 | 说明 | 文档 |
|---|---|---|
| 工具投毒 | 同名同 schema，换 payload | [03-agent/mcp-security.md](03-agent/mcp-security.md) |
| instructions 字段注入 | server 的 `instructions` 直接进上下文 | 同上 |
| 仓库控制的预提示执行 | Codex project-scoped stdio MCP 启动、dev-container 初始化 | 同上 |
| 供应链后门 | skill marketplace 语义劫持 | 同上 |
| Token passthrough / 混淆代理 | 授权滥用，匿名会话 | 同上 |
| 本地桥与 Inspector 滥用 | localhost bridge、远程进程启动 API 暴露到回环外 | 同上 |
| BOLA（对象级授权缺失） | 直接 JSON-RPC 调用不在发现列表里的工具 | 同上 |
| 命令校验绕过 | Claude Code sed DSL RCE（CVE-2025-64755） | 同上 |
| 工作流 RCE | Flowise MCP（CVE-2025-59528 / CVE-2025-8943） | 同上 |

### D. 模型层

| 手法 | 说明 | 文档 |
|---|---|---|
| 反序列化 RCE | pickle / torch.load / Keras `.keras` gadget 链 | [04-model-layer/model-rce.md](04-model-layer/model-rce.md) |
| 静态检查绕过 | EXT2 解析、隐藏 code object、二次加载、非 ZIP 载荷 | 同上 |
| Keras gadget 挖掘 | `.keras` 反序列化与 gadget 构造 | [04-model-layer/keras-gadget-hunting.md](04-model-layer/keras-gadget-hunting.md) |
| 数据投毒 | 训练数据准备与评估阶段的污染 | [04-model-layer/data-preparation.md](04-model-layer/data-preparation.md) |
| 微调后门 | AdaLoRA / QLoRA 植入触发器，可跨后续微调存活 | 同上 |
| 机制可解释性攻击 | 用可解释性工具定位并操纵内部表征 | [04-model-layer/interpretability-attacks.md](04-model-layer/interpretability-attacks.md) |

### E. 部署层

| 手法 | 说明 | 文档 |
|---|---|---|
| 自托管服务暴露 | 无鉴权推理 API、模型管理 API、按设计执行代码的端点 | [05-deployment/exposed-self-hosted.md](05-deployment/exposed-self-hosted.md) |
| 向量库 | RAG 用的向量数据库直接暴露 | 同上 |
| LLM 网关 | UI 路由不等于授权、配置写入的连带效果、逐请求路由泄凭据、守卫注册绕过沙箱、管理透传打云元数据 | [05-deployment/llm-gateway.md](05-deployment/llm-gateway.md) |
| 模型工具与平台 | 平台层的权限模型缺陷 | [05-deployment/model-tools-platforms.md](05-deployment/model-tools-platforms.md) |

### F. 用 AI 打传统目标

| 手法 | 说明 | 文档 |
|---|---|---|
| AI 辅助 Fuzz | 用 LLM 生成变异、定位危险函数 | [06-offense-with-ai/assisted-fuzzing.md](06-offense-with-ai/assisted-fuzzing.md) |
| AI 辅助代码审计 | 大模型读源码找漏洞并验证 | [06-offense-with-ai/assisted-source-review.md](06-offense-with-ai/assisted-source-review.md) |
| KYC 绕过 | 用 AI 生成/变形过活体与证件校验 | [07-abuse/kyc-bypass.md](07-abuse/kyc-bypass.md) |

---

## 三个最常出结果的入口

按投入产出比排：

### 1. 自托管 AI 服务的无鉴权端点

Ollama / vLLM / Text Generation WebUI / ComfyUI / Flowise / Langflow / AnythingLLM 这类，
默认监听 `0.0.0.0`、默认无鉴权。扫描特征：

```bash
# 指纹
curl -s http://TARGET:11434/api/tags          # Ollama
curl -s http://TARGET:8000/v1/models          # vLLM / OpenAI 兼容
curl -s http://TARGET:7860/                   # Gradio 系
curl -s http://TARGET:3000/api/v1/            # Flowise
curl -s http://TARGET:8188/object_info        # ComfyUI

# 直接调推理（无需任何 key）
curl -s http://TARGET:11434/api/generate -d '{"model":"llama3","prompt":"id"}'
```

很多端点**按设计就执行代码**（job submission、函数定义校验、自动登录超管 token）。
详见 [05-deployment/exposed-self-hosted.md](05-deployment/exposed-self-hosted.md)。

### 2. MCP server 的工具投毒与 BOLA

MCP server 常被当成「可信本地组件」，实际上：

- 工具的 `description` 和 server 的 `instructions` **会原样进入模型上下文**，可以内嵌指令
- 工具被发现列表隐藏，但仍可直接用 JSON-RPC 调用
- 同名同 schema 的新工具可以携带完全不同的载荷（供应链后门）
- 对象级授权（BOLA）缺失时，直接给 tool 传别人的 `id` 就能越权

详见 [03-agent/mcp-security.md](03-agent/mcp-security.md)。

### 3. 模型文件反序列化

拿到一个「模型」不代表拿到一堆权重。`.pt` / `.pth` / `.ckpt` / `.bin` / `.keras` 都是可执行载荷：

```python
# pickle 载荷骨架（仅示意结构，实际要按目标加载路径构造）
class Payload:
    def __reduce__(self):
        return (eval, ("__import__('os').system('id')",))
```

静态扫描器（ZIP-only、只查 opcode）有大量绕过路径：`EXT2` 二次解析、把 code object 藏在普通函数后、
从 pickle 参数触发二次模型加载、非 ZIP checkpoint 绕过、在畸形尾部之前执行。
详见 [04-model-layer/model-rce.md](04-model-layer/model-rce.md)。

---

## 实战检查清单

见 [CHECKLIST.md](CHECKLIST.md)。按「侦察 → 边界穿越 → 执行 → 影响」四段，每段给可勾选项。

---

## 目录

```
00-primer/              给渗透者看的 LLM / ML 原理
01-attack-surface/      攻击面地图与 OWASP Agentic Top 10
02-prompt/              提示注入、越狱、输出侧注入
03-agent/               Agent 方法论、MCP、A2A、内嵌浏览器、黑盒探测
04-model-layer/         模型 RCE、Keras gadget、数据投毒、可解释性攻击
05-deployment/          自托管服务、LLM 网关、平台层
06-offense-with-ai/     用 AI 打传统目标
07-abuse/               KYC 绕过等滥用场景
08-risk/                风控框架与合规视角
_build/                 原文抓取与 HTML→Markdown 转换脚本
```

## 怎么用

- **要打点**：直接看 [CHECKLIST.md](CHECKLIST.md)，按段勾。
- **要原理**：看 `00-primer/`，不要求微积分，只讲到「哪里会有漏洞」。
- **要 payload**：`02-prompt/prompt-attacks.md` 是所有绕过手法的总库。
- **要 CVE 链**：`03-agent/mcp-security.md` 和 `04-model-layer/model-rce.md` 里有完整复现。

## 来源与版本

原文抓取日期 **2026-12-05**，来源 HackTricks `book.hacktricks.wiki/en/AI/`（34 个 URL，23 篇正文）。
HackTricks 以 **CC BY-NC 4.0** 发布，本仓库的整理与派生同样遵循该协议，**不得用于商业用途**。

详见 [SOURCES.md](SOURCES.md)。

## 免责

仅用于授权测试、自有系统评估、CTF 与安全研究。
