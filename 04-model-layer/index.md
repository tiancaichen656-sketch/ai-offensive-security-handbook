# 04 · 模型层

| 文件 | 内容 |
|---|---|
| [model-rce.md](model-rce.md) | **模型加载即 RCE**：pickle 绕过、torch.load、CVE-2024-12029、CVE-2025-23298、CVE-2025-13715、LangGraph checkpointer SQLi → MessagePack RCE、MLflow PyFunc |
| [keras-gadget-hunting.md](keras-gadget-hunting.md) | `.keras` 反序列化与 gadget 挖掘 |
| [data-preparation.md](data-preparation.md) | 数据准备与评估阶段的投毒、微调后门（AdaLoRA / QLoRA） |
| [interpretability-attacks.md](interpretability-attacks.md) | 用机制可解释性工具定位并操纵内部表征 |

## 核心认知

**「模型文件」是可执行载荷。** `.pt` / `.pth` / `.ckpt` / `.bin` / `.keras` 都可能带代码。

静态扫描器有大量绕过路径：

- 用 `EXT2` 让 pickle 在解析阶段再次解析
- 把 code object 藏在普通函数后面
- 从 pickle 参数触发**二次**模型加载
- 用非 ZIP checkpoint 绕过只认 ZIP 的扫描器
- 在畸形尾部之前执行（扫描器报错前已经跑完）

`torch.load()` 不带 `weights_only=True` 就是远程代码执行入口。
