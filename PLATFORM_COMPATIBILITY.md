# zTTS-MeloTTS 平台与编译器兼容性

## 规范摘要

- 项目定位：MeloTTS 中文（myshell-ai，PyTorch，MIT）单后端 TTS 服务 + LingoFuse（App `TTS`，端点 `ipc:tts`）+ Pascal 客户端 Demo + 响应式 WebUI（LingoFuse HTTP Bridge）+ 文本文件批量合成 Demo + 独立模型下载器。
- 实现语言：Python 3（服务 `tts_lf_service.py` 与 `src/ttslf/`，标准库 + `vendor/lingofuse`；控制进程实测 Python 3.14.7，worker Python 3.11 + PyTorch 2.6），Object Pascal（`clients/pascal/` + FPC 3.2.2 Demo），Python 标准库 HTTP 服务器/下载器/文件批处理 Demo，PowerShell 脚本。
- 兼容性分级：L1 运行级验证；L2 编译级验证；L3 源码可用未实测；L4 不支持。

## 已验证环境（L1）

- **Windows x64 — 服务端**：Python 3.14.7 运行 `tts_lf_service.py --engines`、`--selftest --engine melotts`，返回 `ok: true`；`--engines` 仅 1 个引擎 `melotts`（python_ok=true、model_ok=true）。
- **Windows x64 — MeloTTS worker（CPU）**：Python 3.11 + PyTorch 2.6.0 + `requirements/engine-melotts-py311.txt`；模型 `melotts-zh` + `bert-base-multilingual-uncased`；44.1 kHz；本轮自检 28 字 duration 3.533 秒、synth 8.527 秒、RTF 2.414；Pascal Demo 合成 6.84 秒、synth 11.88 秒、RTF 1.74（GPU 环境（CUDA），2026-12-22）。
- **Windows x64 — MeloTTS worker（GPU）**：`torch 2.6.0+cu124`，GPU 环境（CUDA，CUDA 12.6 驱动），`torch.cuda.is_available()=True`；`device=cuda` 时自检 `ok: true`，28 字 duration 3.568 秒、synth 7.148 秒、RTF 2.003（GPU 环境（CUDA），2026-12-22）。NVIDIA GPU 较老，短句提升温和，默认仍为 CPU。
- **Windows x64 — Pascal demo（FPC 3.2.2）**：编译 exit 0；`_1511_ZTTS_MeloTTS_CLI.exe --auto` 10/10 PASS，exit 0，覆盖服务拉起/附着、连接、`tts.info`、`tts.list_engines`、`tts.list_voices`、MeloTTS 合成（RIFF/WAVE 校验）、未知引擎错误码、空文本错误码、worker ready、停止服务。证据在 `source-data/demo/`。
- **Windows x64 — LingoFuse HTTP Bridge**：`vendor/lingofuse/bridge.py`（Flask 3.1.3、requests 2.34.2）监听 8081，`POST /TTS/tts.ping`、`POST /TTS/tts.synthesize` 实测成功；`--timeout 300000` 避免首次加载超时。
- **Windows x64 — WebUI 1512**：`serve_web_demo.py`（标准库，8091）提供响应式桌面页与窄屏页；`/api/health` 返回 `ok=true`；真实合成 7.33–7.48 秒 WAV（RTF 0.73–0.93），60 字请求合成 7.832 秒（RTF 1.574）；`/audio/<wav>` 支持 Range 206；桌面与窄屏截图已存 `demos/screenshots/`。
- **Windows x64 — 文件批处理 1513**：`text_file_demo.py` 读取 `sample_zh.txt` 3 段，经 HTTP Bridge 合成 3/3 成功，总时长 25.88 秒，平均 RTF 0.80，生成 3 个 WAV、`manifest.json` 与 `report.html`。
- **模型下载器**：`download_models.py` 仅用 Python 标准库；对 `<tts-workspace>` 执行 `--check --hash` 返回 2/2 模型完整（8/8 文件：`melotts-zh` 2 文件 198.1 MB，`bert-base-multilingual-uncased` 6 文件 1.3 GB）；8/8 文件 ModelScope URL Range 请求返回 HTTP 200/206。

## 未验证或明确不支持

- Linux、macOS、ARM 等平台未编译、未运行；LingoFuse 原生库与 Z 系 Pascal 单元需按平台另行提供。
- Delphi 运行期：未验证，本仓库只提供 FPC 3.2.2 实测记录。
- 仅 MeloTTS 中文单后端、单音色 `ZH`；未启用英语、日语、法语、西班牙语模型。
- 没有原生桌面 GUI；提供 Pascal 命令行 Demo、响应式 WebUI（手机/电脑浏览器）与文本文件批量 Demo。
- 长文本自动分段（WebUI 单次最多 2000 字）与参考音频克隆未实现；文件批处理按空行/行手动分段。

## 构建链与运行环境

- 控制进程：Python 3.10+（实测 3.14.7），服务核心无第三方包；`vendor/lingofuse` 绑定 4 个原生 DLL（`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`，由 `scripts/fetch_runtime.ps1` 复制，不入 Git）；HTTP Bridge 需 Flask + requests。
- Worker：Python 3.11 虚拟环境，依赖锁定在 `requirements/engine-melotts-py311.txt`（torch/torchaudio 2.6.0 需先按 CPU 或 CUDA 索引单独安装）；`config/service.json` 的 `python` 指向 `${TTS_LAB_ROOT}/envs/torchbase/Scripts/python.exe`，`repo_dir` 指向 `${REPO_ROOT}/engines/MeloTTS`。
- 模型文件：`config/models.json` 固定 8 个运行文件的大小与 SHA256，模型源为 `PassByYou888/tts-lf-melotts`（中文模型 prefix 空，BERT prefix `bert-base-multilingual-uncased`）。
- Pascal Demo：Lazarus 4.8 / FPC 3.2.2，`scripts/build_pascal_demo.ps1` 调用 `fpc.exe -Mdelphi`，链接 `clients/pascal/`、Z 核心库与 LingoFuse Pascal 绑定。
- 截图规范：真实运行截图 PNG 经 `<docs-kb>\_tools\png2jpg\png2jpg.exe` 转 JPG（质量 50），尺寸逐一核对，原 PNG 不入库；README 末尾嵌入 JPG 并附说明。