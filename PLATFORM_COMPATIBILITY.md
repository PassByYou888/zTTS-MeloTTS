# zTTS-MeloTTS 平台与编译器兼容性

## 规范摘要

- 项目定位：MeloTTS 中文（myshell-ai，PyTorch，MIT）单后端 TTS 服务 + LingoFuse（App `TTS`，端点 `ipc:tts`）+ Pascal 客户端与命令行 Demo + 独立模型下载器。
- 实现语言：Python 3（服务 `tts_lf_service.py` 与 `src/ttslf/`，标准库 + `vendor/lingofuse`；实测控制进程 Python 3.14.7，worker Python 3.11 虚拟环境 + PyTorch 2.6），Object Pascal（`clients/pascal/` + FPC 3.2.2 Demo），Python 标准库下载器，PowerShell 脚本。
- 兼容性分级：L1 运行级验证；L2 编译级验证；L3 源码可用未实测；L4 不支持。

## 已验证环境（L1）

- **Windows x64 — 服务端**：Python 3.14.7 运行 `tts_lf_service.py --engines`、`--selftest --engine melotts`，返回 `ok: true`；`--engines` 仅 1 个引擎 `melotts`（python_ok=true、model_ok=true）。
- **Windows x64 — MeloTTS worker**：Python 3.11 + PyTorch 2.6 CPU + `requirements/engine-melotts-py311.txt`；模型 `melotts-zh` + `bert-base-multilingual-uncased`；44.1 kHz；本次交付自检 4.822 秒 WAV、`synth_s=9.146`、RTF 1.897；Pascal Demo 合成 6.819 秒、`synth_s=10.642`、RTF 1.561（AIBASE5，2026-12-22）。
- **Windows x64 — Pascal demo（FPC 3.2.2）**：编译 exit 0；`_1511_ZTTS_MeloTTS_CLI.exe --auto` 10/10 PASS，exit 0，覆盖服务拉起/附着、连接、`tts.info`、`tts.list_engines`、`tts.list_voices`、MeloTTS 合成（RIFF/WAVE 校验）、未知引擎错误码、空文本错误码、worker ready、停止服务。证据在 `source-data/demo/`。
- **模型下载器**：`download_models.py` 仅用 Python 标准库；对 `D:\TTS_Lab` 执行 `--check --hash` 返回 2/2 模型完整（8/8 文件：`melotts-zh` 2 文件 198.1 MB，`bert-base-multilingual-uncased` 6 文件 1.3 GB）；8/8 文件 ModelScope URL Range 请求返回 HTTP 200/206。

## 未验证或明确不支持

- Linux、macOS、ARM 等平台未编译、未运行；LingoFuse 原生库与 Z 系 Pascal 单元需按平台另行提供。
- Delphi 运行期：未验证，本仓库只提供 FPC 3.2.2 实测记录。
- 仅 MeloTTS 中文单后端、单音色 `ZH`；未启用英语、日语、法语、西班牙语模型；没有 GPU 推理验收（TTS-LF 历史实测 P40 GPU 反而更慢，故默认 CPU）。
- 无图形界面；Demo 只有命令行自检。
- 长文本自动分段、参考音频克隆未实现。

## 构建链与运行环境

- 控制进程：Python 3.10+（实测 3.14.7），无第三方包；`vendor/lingofuse` 绑定 4 个原生 DLL（`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`，由 `scripts/fetch_runtime.ps1` 复制，不入 Git）。
- Worker：Python 3.11 虚拟环境，依赖锁定在 `requirements/engine-melotts-py311.txt`（torch/torchaudio 2.6.0 需先按 CPU 或 CUDA 索引单独安装）；`config/service.json` 的 `python` 指向 `${TTS_LAB_ROOT}/envs/torchbase/Scripts/python.exe`，`repo_dir` 指向 ${REPO_ROOT}/engines/MeloTTS。
- Pascal Demo：Lazarus 4.8 / FPC 3.2.2，`scripts/build_pascal_demo.ps1` 调用 `fpc.exe -Mdelphi`，链接 `clients/pascal/`、Z 核心库与 LingoFuse Pascal 绑定。
- 模型文件：`config/models.json` 固定 8 个运行文件的大小与 SHA256，模型源为 `PassByYou888/tts-lf-melotts`（中文模型 prefix 空，BERT prefix `bert-base-multilingual-uncased`）。
