# 第三方许可证原文（LICENSES/）

- `zTTS-MeloTTS-Apache-2.0.txt`：本项目代码与文档的 Apache-2.0 原文（与仓库根 `LICENSE` 相同）。
- `MeloTTS-MIT.txt`：MeloTTS 上游源码（https://github.com/myshell-ai/MeloTTS ）MIT 许可证原文（Copyright (c) 2024 MyShell.ai）。
- `bert-base-multilingual-uncased-Apache-2.0.txt`：离线 BERT 模型（https://huggingface.co/bert-base-multilingual-uncased ）Apache-2.0 原文。
- `lingofuse-MIT.txt`：LingoFuse（Python 与 Pascal 绑定）MIT 许可证原文（Copyright (c) 2026 老张）。

模型权重与 LingoFuse 原生 DLL 不随 Git 仓库分发；模型从 ModelScope `PassByYou888/tts-lf-melotts` 下载，DLL 由 `scripts/fetch_runtime.ps1` 从本机 LingoFuse 目录复制。详见 `THIRD_PARTY_NOTICES.md`。
