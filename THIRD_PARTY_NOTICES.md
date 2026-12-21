# Third-Party Notices

zTTS-MeloTTS 自有代码与文档（`tts_lf_service.py`、`src/ttslf/`、`clients/pascal/` 的 `TTS.*.pas` 与 demo、`scripts/`、`docs/`）以 Apache-2.0 发布，见 `LICENSE`。本仓库派生自 TTS-LF 0.1.0 的单后端（MeloTTS）运行部件，并复制自作者的 `TTSPascal_Demo` 进行单后端改编。

## 1. 随仓库包含的第三方源码

- **MeloTTS 上游源码 `engines/MeloTTS/`（90 文件）**：来源 https://github.com/myshell-ai/MeloTTS ，Copyright (c) 2024 MyShell.ai，MIT 许可，许可证原文见 `LICENSES/MeloTTS-MIT.txt`。本地修改：`melo/text/__init__.py` 的 `get_bert` 改为按当前语言按需导入 BERT 模块（避免 Windows 上未安装日/韩/法/西依赖时导入失败），仅服务于中文 `ZH` / `ZH_MIX_EN` 路径；其余文件为上游副本。
- **LingoFuse Python 绑定 `vendor/lingofuse/`**：来源 LingoFuse 项目（作者 `<lingofuse-root>\py\lingofuse`），许可 MIT（Copyright (c) 2026 老张），仅 Python 源码，供服务进程调用 LingoFuse 原生 DLL；未修改。许可证原文见 `LICENSES/lingofuse-MIT.txt`。
- **Pascal 侧 LingoFuse 绑定 `clients/pascal/lingofuse_import.pas`、`lingofuse_helper.pas`**：同上，MIT。
- **Pascal 客户端与 Demo 单元 `clients/pascal/TTS.*.pas` 与 `demos/pascal/_1511_ZTTS_MeloTTS_CLI/ztTTS_MeloTTS_demo_cli.lpr`**：来自本项目的 TTS-LF / TTSPascal_Demo（Apache-2.0，作者），已按单后端 MeloTTS 改编（8 引擎断言改为 10 项单引擎检查，demo 编号 1511）。

## 2. 不随仓库分发的二进制与模型

- **LingoFuse 原生运行时**：`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`；由 `scripts/fetch_runtime.ps1` 从本机 LingoFuse 发行目录复制，不进入 Git。LingoFuse 为 MIT；mimalloc 为 MIT（https://github.com/microsoft/mimalloc）。
- **MeloTTS 中文模型**：上游 myshell-ai/MeloTTS-Chinese（MIT），`checkpoint.pth`（207,770,124 B）与 `config.json`；权重来自 https://huggingface.co/myshell-ai/MeloTTS-Chinese 的公开镜像。
- **离线 BERT `bert-base-multilingual-uncased`**：上游 https://huggingface.co/bert-base-multilingual-uncased ，Apache-2.0，许可证原文见 `LICENSES/bert-base-multilingual-uncased-Apache-2.0.txt`；本仓库 worker 通过本地路径映射加载，不访问 HuggingFace。
- **默认下载源**：独立 ModelScope 仓库 `PassByYou888/tts-lf-melotts`（https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts ），仅作国内镜像收集，不主张对第三方模型权重的新增版权；再次分发须保留上游许可与归属。
- **模型下载器**：`download_models.py` 与 `scripts/download_models.py` 仅用 Python 标准库，清单 `config/models.json` 记录每个运行文件的字节数与 SHA256。

## 3. 第三方运行依赖（未随仓库分发）

- PyTorch 2.6.0 / torchaudio 2.6.0（BSD-3-Clause，https://github.com/pytorch/pytorch ），其余 Python 依赖（cn2an、pypinyin、jieba、transformers 4.27.4、librosa、soundfile 等）完整列表见 `requirements/engine-melotts-py311.txt`。
- Python、Lazarus/FPC、Z 系核心库（Z.Core 等）各自遵循其上游许可；本仓库不随 Git 分发 Z 系源码与 FPC 编译器。
- PowerShell 脚本用于复制运行时与编译 Demo，仅依赖 Windows PowerShell。

## 4. 备注

- 若将模型或其镜像用于商业产品，请按上游 MeloTTS（MIT）与 bert-base-multilingual-uncased（Apache-2.0）许可自行核对义务；MIT 与 Apache-2.0 的注意义务见 `LICENSES/` 原文。
