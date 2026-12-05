# 来源与授权

## 原始来源

全部技术内容抓取自 **[HackTricks](https://book.hacktricks.wiki/en/AI/index.html)** 的 AI Security 章节。

- 站点：`https://book.hacktricks.wiki/en/AI/`
- 项目仓库：[carlospolop/hacktricks](https://github.com/carlospolop/hacktricks)
- 抓取日期：**2026-12-05**
- 抓取范围：`sitemap.xml` 中 `/en/AI/` 前缀下全部 **34 个 URL**，正文 **23 篇**
- 抓取方式：`sitemap.xml` → 逐页 HTML → 提取 `<main id="main-content">` → 转 Markdown
- 转换脚本：[`_build/html2md.py`](../_build/html2md.py)

## 原始文件对照

| 本仓库文件 | HackTricks 原路径 |
|---|---|
| `00-primer/llm-architecture.md` | `AI/AI-Deep-Learning.html` |
| `00-primer/supervised-learning.md` | `AI/AI-Supervised-Learning-Algorithms.html` |
| `00-primer/unsupervised-learning.md` | `AI/AI-Unsupervised-Learning-Algorithms.html` |
| `00-primer/reinforcement-learning.md` | `AI/AI-Reinforcement-Learning-Algorithms.html` |
| `02-prompt/prompt-attacks.md` | `AI/AI-Prompts.html` |
| `03-agent/agent-methodology.md` | `AI/AI-Agent-Security-Methodology.html` |
| `03-agent/a2a-protocol.md` | `AI/AI-A2A-Protocol.html` |
| `03-agent/mcp-security.md` | `AI/AI-MCP-Servers.html` |
| `03-agent/embedded-browser.md` | `AI/AI-Embedded-Browser-Trust-Boundaries.html` |
| `03-agent/blackbox-pentester-bots.md` | `AI/Web-Black-Box-AI-Pentester-Bots.html` |
| `03-agent/burp-mcp.md` | `AI/AI-Burp-MCP.html` |
| `04-model-layer/model-rce.md` | `AI/AI-Models-RCE.html` |
| `04-model-layer/keras-gadget-hunting.md` | `AI/keras-model-deserialization-rce-and-gadget-hunting.html` |
| `04-model-layer/data-preparation.md` | `AI/AI-Model-Data-Preparation-and-Evaluation.html` |
| `04-model-layer/interpretability-attacks.md` | `AI/AI-Mechanistic-Interpretability-Adversarial-Attacks.html` |
| `05-deployment/exposed-self-hosted.md` | `AI/AI-Exposed-Self-Hosted-AI-Services.html` |
| `05-deployment/llm-gateway.md` | `AI/AI-LLM-Gateway-Security.html` |
| `05-deployment/model-tools-platforms.md` | `AI/AI-Model-Tools-and-Platforms.html` |
| `06-offense-with-ai/assisted-fuzzing.md` | `AI/AI-Assisted-Fuzzing-and-Vulnerability-Discovery.html` |
| `06-offense-with-ai/assisted-source-review.md` | `AI/AI-Assisted-Source-Review-and-Vulnerability-Validation.html` |
| `07-abuse/kyc-bypass.md` | `AI/KYC-Bypass-Using-AI.html` |
| `08-risk/risk-frameworks.md` | `AI/AI-Risk-Frameworks.html` |

## 本仓库原创部分

以下内容由本仓库撰写，不在 HackTricks 原文中：

- `README.md` — 攻击面地图、五个信任边界模型、入口选型
- `01-attack-surface/map.md` — 数据流图、层间信任不一致对照、OWASP 标签映射、按目标类型的优先级
- `CHECKLIST.md` — 四阶段实战清单、端口指纹表、报告要求、判无效原因
- `SOURCES.md` — 本文件
- 各目录的 `index.md` — 导航与阅读指引

## 许可协议

HackTricks 原文以 **Creative Commons Attribution-NonCommercial 4.0 International (CC BY-NC 4.0)** 发布。
本仓库作为其派生作品，同样以 **CC BY-NC 4.0** 发布，不得用于商业用途。

- 协议全文：<https://creativecommons.org/licenses/by-nc/4.0/legalcode>
- 署名：`HackTricks — Carlos Polop and contributors, https://book.hacktricks.wiki`
- 修改说明：本仓库对原文做了以下改动——HTML 转 Markdown、去除站点导航与赞助块、按主题重新归类、补充中文导读与检查清单

## 引用说明

原文中出现的 `[1]` `[2]` 等角标，对应 HackTricks 原文末尾的 References 段落，本仓库保留原样。
需要核对原始出处时，请回溯上表对应的 HackTricks 页面。

## 免责

本项目仅用于授权安全测试、自有系统评估、CTF 竞赛与安全研究。
使用者需自行确保对目标具备合法授权。
