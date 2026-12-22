# zTTS-MeloTTS

**独立单后端文本转语音（TTS）项目：MeloTTS 中文模型（myshell-ai，PyTorch，MIT）+ LingoFuse 服务 + Pascal 客户端 Demo + 响应式 WebUI / 手机网页 Demo + 文本文件批量合成 Demo。**

zTTS 系列把每个 TTS 后端拆成一个可独立下载、独立运行、独立发布的开源项目。本仓库是系列第 2 个：`zTTS-MeloTTS`，只包含 MeloTTS 中文一个后端，默认从独立 ModelScope 仓库 `PassByYou888/tts-lf-melotts` 下载模型与离线 BERT，不依赖多引擎合集。

## 功能概览

- **单引擎 Python 服务**：`tts_lf_service.py` 通过 LingoFuse 暴露 App `TTS`（端点 `ipc:tts`），只注册 `melotts` 一个引擎，模型加载与合成都由 `src/ttslf/workers/melotts.py` 完成。
- **MeloTTS 中文（PyTorch）**：中文女声 `ZH`，44.1 kHz；默认 CPU 推理，也支持 GPU（CUDA）推理，二者均已实测。
- **随仓内置上游源码**：`engines/MeloTTS/`（myshell-ai/MeloTTS，MIT，90 文件）随 Git 分发，无需联网克隆；仅在 `melo/text/__init__.py` 做了按语言按需导入 BERT 模块的 Windows 兼容精简。
- **独立模型下载器**：`download_models.py`（仅 Python 标准库）按 `config/models.json` 从 `PassByYou888/tts-lf-melotts` 下载 2 组模型共 8 个文件（MeloTTS 中文 198.1 MB + `bert-base-multilingual-uncased` 1.3 GB），支持大小校验、SHA256 校验与 `.part` 断点续传。
- **Pascal 客户端与命令行 Demo（1511）**：`clients/pascal/` 为客户端单元，`demos/pascal/_1511_ZTTS_MeloTTS_CLI/ztTTS_MeloTTS_demo_cli.lpr` 复制自 `TTSPascal_Demo` 并改编为单后端 10 项自检。
- **响应式 WebUI / 手机网页 Demo（1512）**：`demos/web/_1512_ZTTS_MeloTTS_WebUI/`，桌面与手机浏览器输入文字，经 LingoFuse HTTP Bridge 的 `POST /TTS/tts.synthesize` 合成、播放、下载 WAV。
- **文本文件批量合成 Demo（1513）**：`demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/`，读取 `.txt` 逐段合成，输出编号 WAV、`manifest.json` 与带播放器的 `report.html`。
- **实测验证**：Windows x64 上 FPC 3.2.2 编译通过；Pascal Demo `10/10 PASS`；服务自检 CPU 与 CUDA 均 `ok=true`；WebUI 与文件批处理 Demo 均真实合成成功；模型校验 `2/2`（8/8 文件）。

## CPU 与 GPU 可以运行吗？

- **CPU：可以，默认模式。** `config/service.json` 中 `device` 默认是 `cpu`；只装 CPU 版 PyTorch 即可运行。GPU 环境（CUDA，Windows x64）实测自检 `ok=true`，RTF 约 0.7–2.5（文本越长、预热后越快）。
- **GPU：可以，已验证。** worker 把 `device` 传给 `melo.api.TTS(..., device=...)`，填 `cuda` 或 `cuda:0` 即可。GPU 环境（CUDA，CUDA 12.6，`torch 2.6.0+cu124`）实测 `torch.cuda.is_available()=True`；同一段 28 字自检 GPU 为 synth 7.148 秒 / RTF 2.003，CPU 对照为 synth 8.527 秒 / RTF 2.414。NVIDIA GPU 较老，单句短文本下 GPU 提升温和，所以默认仍选 CPU；较新 GPU 或长文本可切 `cuda`。
- 详细安装步骤、依赖分类与排错见 [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md)。

## Python 依赖包说明

仓库分三层 Python 环境，互不混装：

1. **控制进程与工具脚本**（`tts_lf_service.py`、`download_models.py`、`src/ttslf/`）：Python 3.10+（实测 3.14.7），仅标准库 + 随仓 `vendor/lingofuse`，无第三方包。
2. **MeloTTS worker 推理环境**（`src/ttslf/workers/melotts.py`）：Python 3.11（实测 3.11.18），先装 `torch==2.6.0` 与 `torchaudio==2.6.0`，再装 `requirements/engine-melotts-py311.txt` 里锁定的 97 个包：
   - 文本/多语言前端：`transformers==4.27.4`、`tokenizers==0.13.3`、`cn2an==0.5.24`、`pypinyin==0.56.0`、`jieba==0.42.1`、`g2p-en==2.1.0`、`eng_to_ipa==0.0.2`、`fugashi==1.3.0`、`unidic-lite==1.0.8`、`mecab-python3==1.0.9`、`langid==1.1.6`、`num2words==0.5.14` 等；
   - 音频读写/重采样：`soundfile==0.14.0`、`librosa==0.9.1`、`pydub==0.25.1`、`resampy==0.4.3`、`scipy==1.17.1`、`numpy==2.4.6`、`numba==0.68.1` 等；
   - 模型/缓存基础库：`huggingface_hub==0.36.2`、`cached_path==1.8.10`、`requests==2.34.2` 等。
   - `engines/MeloTTS` 已随仓，**不需要 `pip install melo`**；BERT 从本地目录加载，不访问 HuggingFace。
3. **LingoFuse HTTP Bridge 与可选 Demo**：WebUI / 文件批处理 Demo 需要控制进程 Python 安装 `flask` 与 `requests`（实测 Flask 3.1.3、requests 2.34.2）；`serve_web_demo.py` 与 `text_file_demo.py` 只用标准库。Pascal Demo 不需要 Flask/requests。

CPU / GPU 两种 worker 安装命令：

```powershell
# CPU（默认，推荐先跑通）
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt

# GPU（CUDA 12.4 版 wheel；随后把 config\service.json 中 device 改为 cuda）
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cu124
```

## 模型仓库在哪下载？

- 独立 ModelScope 仓库：https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts
- 2 组模型、8 个文件、约 1.55 GB：
  - `melotts-zh`：`checkpoint.pth`（207,770,124 B）+ `config.json`（2,296 B），落盘 `%TTS_LAB_ROOT%\models\melotts-zh\`；
  - `bert-base-multilingual-uncased`：`config.json`、`model.safetensors`、`pytorch_model.bin`、`tokenizer.json`、`tokenizer_config.json`、`vocab.txt`，落盘 `%TTS_LAB_ROOT%\models\bert-base-multilingual-uncased\`。
- 下载与校验：

```powershell
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
python scripts\download_models.py --hash          # 下载（.part 断点续传 + 大小校验）
python scripts\download_models.py --check --hash  # 仅本地校验大小与 SHA256
```

预期：`模型完整 2 / 2，缺失文件 0，异常文件 0`。模型权重不入 Git；`engines/MeloTTS` 随仓源码（MIT）；模型来源与许可详见 [`docs/MODELS.md`](docs/MODELS.md)。

## 快速开始（Windows x64）

### 1. 准备数据根目录

服务端用 `TTS_LAB_ROOT` 指定数据根目录（模型、worker venv、输出目录都在它下面）。不设置时默认是 `<仓库>\data`。下面以仓库内 `data` 为例：

```powershell
cd <仓库目录>
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
```

### 2. 下载并校验模型

```powershell
python scripts\download_models.py --hash
python scripts\download_models.py --check --hash
```

如果已有模型（例如作者机器 `<tts-workspace>`），可直接把 `TTS_LAB_ROOT` 指向已有数据根后 `--check --hash`。

### 3. 准备 worker 的 Python 3.11 环境

```powershell
<Python>\python.exe -m venv "%TTS_LAB_ROOT%\envs\torchbase"
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt
```

`config\service.json` 里该引擎的 `python` 默认指向 `${TTS_LAB_ROOT}\envs\torchbase\Scripts\python.exe`，也可自行修改；MeloTTS 源码路径为 `${REPO_ROOT}\engines\MeloTTS`，无需另行克隆。

### 4. 启动服务与自检

控制进程只需要 Python 标准库（实测 Python 3.14.7）：

```powershell
python -X utf8 tts_lf_service.py --engines
python -X utf8 tts_lf_service.py --selftest --engine melotts --text "你好，这里是 zTTS-MeloTTS 单后端语音服务的合成自检。"
# 常驻服务（注册 LingoFuse App TTS / 端点 ipc:tts）
python -X utf8 tts_lf_service.py --endpoint ipc:tts
# 或使用脚本
powershell -ExecutionPolicy Bypass -File scripts\start_service.ps1 -Foreground
```

### 5. 启动 LingoFuse HTTP Bridge（WebUI / 文件批量 Demo 需要）

```powershell
python -m pip install flask requests
python -X utf8 vendor\lingofuse\bridge.py --endpoint ipc:tts --app TTS --port 8081 --timeout 300000 --no-precheck
```

Bridge 把 HTTP `POST /TTS/tts.synthesize` 转为 LingoFuse Call 发给 App `TTS`（`ipc:tts`）。

### 6. 一键启动 WebUI / 手机网页 Demo（同时启动服务 + Bridge + Web）

```powershell
$env:TTS_LAB_ROOT = '<tts-workspace>'
$env:TTS_LF_PYTHON = '<Python>\python.exe'
powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1
```

- 电脑打开 `http://127.0.0.1:8091/`；手机与电脑在同一 Wi-Fi 时打开脚本打印的 `http://<电脑局域网IP>:8091/`。
- 停止：同一条命令末尾加 `-Stop`。
- 默认端口 8091 用于避开其他服务占用的 8090，可改 `-WebPort` / `-BridgePort`。

### 7. 运行文本文件批量 Demo

```powershell
python -X utf8 demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\text_file_demo.py `
  --file demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\sample_zh.txt `
  --out-dir <tts-workspace>\out\file_demo_1513 --title "zTTS-MeloTTS 文件合成演示"
```

打开输出目录的 `report.html` 试听并下载；详见 [`demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/README.md`](demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/README.md)。

### 8. 准备 LingoFuse 原生 DLL 并编译 Pascal Demo

Pascal 端需要 4 个 LingoFuse 原生 DLL（`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`），不随 Git 仓库分发：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source <lingofuse-root>\Binary
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
```

编译需要 Lazarus 4.8 / FPC 3.2.2（`<Lazarus>\fpc\3.2.2\bin\x86_64-win64\fpc.exe`）、Z 系核心库 Pascal 单元（`<core-lib>` 或 `<workspace>\rootlink`）以及 LingoFuse Pascal 绑定（`<lingofuse-root>\pascal` 或 `<workspace>\rootlink\LingoFuse\pascal`）。完整构建说明见 [`docs/BUILD_AND_RUN.md`](docs/BUILD_AND_RUN.md)。

### 9. 运行 Pascal Demo

```powershell
$env:TTS_LF_PYTHON = '<Python>\python.exe'   # 可选：控制进程 Python
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --auto
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --synth --engine=melotts --text="你好，世界"
```

`--auto` 自动拉起单引擎服务、执行 10 项检查并停止服务，结果写入 `demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI_result.json` 与 `_run.log`。本次交付实测输出：`RESULT: 10/10 PASS`（exit 0）。

## 架构

```mermaid
flowchart LR
  P["Pascal CLI 1511"] -->|"LingoFuse ipc:tts (App TTS)"| S["tts_lf_service.py (Python 控制进程)"]
  W["WebUI 1512 (桌面 / 手机浏览器)"] --> H["serve_web_demo.py :8091"]
  F["File Batch 1513 (text_file_demo.py)"] -->|"POST /TTS/tts.synthesize"| B["LingoFuse HTTP Bridge :8081 (vendor/lingofuse/bridge.py)"]
  H -->|"POST /TTS/tts.synthesize"| B
  B --> S
  S --> C["worker: melotts.py (torchbase venv + PyTorch, CPU 默认 / CUDA 可选)"]
  C --> D["engines/MeloTTS (随仓上游源码)"]
  C --> E["data/models/melotts-zh + bert-base-multilingual-uncased"]
  C --> O["WAV 输出 (44.1 kHz)"]
```

## 目录结构

- `tts_lf_service.py`：服务入口（`--info`、`--engines`、`--selftest --engine melotts`、常驻服务）。
- `src/ttslf/`：服务配置、引擎管理、LingoFuse 传输、协议与唯一 worker `workers/melotts.py`。
- `engines/MeloTTS/`：随仓内置的 myshell-ai/MeloTTS 上游源码（MIT，90 文件，含按语言按需导入 BERT 的本地精简）。
- `config/models.json`：2 组模型清单（`melotts-zh` 与 `bert-base-multilingual-uncased`，共 8 个文件，大小与 SHA256，来源 `PassByYou888/tts-lf-melotts`）。
- `config/service.json`：唯一引擎 `melotts` 的服务配置（`device` 默认 `cpu`，可改 `cuda`）。
- `download_models.py`、`scripts/download_models.py`：模型下载与校验。
- `vendor/lingofuse/`：LingoFuse Python 绑定与 HTTP Bridge（MIT，供服务进程与 WebUI 调用原生 DLL）。
- `clients/pascal/`：Pascal 客户端单元（`TTS.Client.pas`、`TTS.Service.Manager.pas` 等 7 个单元与 LingoFuse 绑定）。
- `demos/pascal/_1511_ZTTS_MeloTTS_CLI/`：Pascal 命令行 Demo 源码；编译产物在 `demos/pascal/Binary/`（exe/dll 由 `.gitignore` 忽略）。
- `demos/web/_1512_ZTTS_MeloTTS_WebUI/`：响应式 WebUI / 手机网页 Demo（`index.html`、`serve_web_demo.py`、`start_web_demo.ps1`）。
- `demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/`：文本文件批量合成 Demo（`text_file_demo.py`、`sample_zh.txt`）。
- `demos/screenshots/`：真实运行截图（JPG，位于 README 最下方）。
- `source-data/`：真实运行证据（Pascal Demo 结果、下载校验日志）。
- `docs/`：依赖说明、模型说明、Demo 总览、构建运行与 API 文档。
- `LICENSES/`、`THIRD_PARTY_NOTICES.md`、`LICENSE`：许可证与第三方声明。

## 实测记录（2026-12-22，GPU 环境（CUDA），Windows x64 + GPU 环境（CUDA））

- **Pascal Demo 10/10 PASS**：`service_ready`、`client_connect`、`info`、`list_engines`、`list_voices_melotts`、`synth_melotts`、`error_unknown_engine`、`error_empty_text`、`workers_ready`、`service_stopped`；合成 6.84 秒 WAV（44.1 kHz，603,494 B），synth 11.88 秒，RTF 1.74。
- **服务自检（CPU）**：28 字文本，duration 3.533 秒，synth 8.527 秒，RTF 2.414，`ok=true`。
- **服务自检（GPU/CUDA）**：同样 28 字，`device=cuda`，duration 3.568 秒，synth 7.148 秒，RTF 2.003，`ok=true`。
- **WebUI Demo**：`/api/health` 返回 `ok=true`；桌面与窄屏页面真实合成 7.33–7.48 秒 WAV，RTF 0.73–0.93；`/api/synthesize` 60 字长句合成 7.832 秒，RTF 1.574。
- **文件批处理 Demo**：3/3 段成功，总时长 25.88 秒，平均 RTF 0.80，生成 3 个 WAV、`manifest.json`、`report.html`。
- **模型校验**：`download_models.py --dest <tts-workspace> --check --hash` 返回 2/2 模型完整（`melotts-zh` 2 文件 198.1 MB，`bert-base-multilingual-uncased` 6 文件 1.3 GB）；8/8 文件 ModelScope URL 可达。
- 证据文件：`source-data/demo/_1511_ZTTS_MeloTTS_CLI_result.json`、`source-data/demo/_1511_ZTTS_MeloTTS_CLI_run.log`、`source-data/demo/pascal_melotts_demo.wav`、`source-data/download_test.log`。

## 模型与上游

- 模型：MeloTTS 中文（myshell-ai/MeloTTS-Chinese，MIT）+ `bert-base-multilingual-uncased`（Apache-2.0）；上游代码 https://github.com/myshell-ai/MeloTTS 。
- 独立 ModelScope 仓库：https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts （本仓库默认下载源；仅作收集与国内镜像，不主张对第三方模型权重的新增版权）。
- 本仓库由 TTS-LF 的单后端运行部件拆分而来（TTS-LF 版本 0.1.0），仅保留 MeloTTS 所需服务、worker、随仓上游源码、模型清单与配置；Pascal Demo 源码复制自作者的 `TTSPascal_Demo` 并按单后端改写；WebUI 与文件批处理 Demo 为本仓库新增。

## 已知范围

- 仅 Windows x64 上实测；Linux/macOS/ARM 未验证。
- 仅 MeloTTS 中文（PyTorch）一个后端；不包含其它 TTS 引擎。
- 桌面没有原生 GUI；提供 Pascal 命令行 Demo、响应式 WebUI（手机/电脑浏览器）与文本文件批量 Demo。
- 默认 CPU 推理；GPU（CUDA 12.4 wheel + NVIDIA GPU）已实测可用，输出采样的随机性会使个别时长/Rtf 略有波动。
- 本项目不随 Git 分发模型权重和 LingoFuse 原生 DLL；`engines/MeloTTS` 为随仓上游源码（MIT）。

## 文档

- [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md)：依赖包、CPU/GPU 支持、安装与排错。
- [`docs/MODELS.md`](docs/MODELS.md)：模型仓库、文件清单、SHA256、下载与离线 BERT。
- [`docs/DEMOS.md`](docs/DEMOS.md)：1511 / 1512 / 1513 三个 Demo 的链路、启动与实测。
- [`docs/BUILD_AND_RUN.md`](docs/BUILD_AND_RUN.md)：从零构建、服务启动、Pascal 编译与运行。
- [`docs/API.md`](docs/API.md)：LingoFuse API 与 HTTP Bridge 路由说明。
- [`PLATFORM_COMPATIBILITY.md`](PLATFORM_COMPATIBILITY.md)：平台/编译器已验证范围。

## 许可证

- 本仓库自有代码与文档：Apache-2.0，见 `LICENSE`。
- 第三方源码、模型权重与依赖许可：见 `THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。

## Demo 截图

### 1511 · Pascal CLI 10/10 PASS 实测输出

![Pascal CLI 10/10 PASS](demos/screenshots/1511_pascal_cli.jpg)

### 1512 · WebUI 桌面端（LingoFuse HTTP Bridge → ipc:tts）

![WebUI 桌面端](demos/screenshots/1512_webui_desktop.jpg)

### 1512 · WebUI 窄屏 / 手机布局

![WebUI 手机布局](demos/screenshots/1512_webui_mobile.jpg)

### 1513 · 文本文件批量合成报告（report.html）

![文件批处理报告](demos/screenshots/1513_file_batch.jpg)

---

## 技术体系构成

按项目源码文件归类：

- 音频编解码与语音体系（S16）
- 跨语言 RPC 与分布式体系（S07）
- AI 体系（S17）

## 代码量统计

- 代码行（非空、非注释）：33,103 行
- 物理行：42,118 行
- 代码文件：130 个
- 语言构成：Python 27,281 行（82.4%）；Pascal 5,182 行（15.7%）；HTML/CSS 383 行（1.2%）；Shell/Bat/PS 257 行（0.8%）
- 统计口径：代码行为非空且非注释行，不统计二进制、窗体与工程描述文件。
