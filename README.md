# zTTS-MeloTTS

> **Z 系开源项目导航**：本项目属于 Z 系开源生态。项目入口 [zpascal.net/capabilities.html?cat=speech](https://zpascal.net/capabilities.html?cat=speech) · 能力与下载总览 [zpascal.net](https://zpascal.net/) · 桌面工作台 [Z-Studio](https://zpascal.net/zstudio.html) · 开源主页 [GitHub @PassByYou888](https://github.com/PassByYou888) · 问题反馈 [Issues](https://github.com/PassByYou888/zTTS-MeloTTS/issues)

> 中文版：[README.md](README.md) | English version: [README_en.md](README_en.md)

> **开发理念：以人类为中心，借助 AI 的力量。** 老张的所有项目都坚持这一原则：离开 AI 之后，人类仍然可以胜任并接手现有的开发。例如，你现在使用一个仓库的代码继续开发，可以完全脱离 AI，依靠源码、文档和常规工程流程独立完成；AI 只是加速开发的力量，不是接手项目的门槛。

**单后端独立语音合成（TTS）项目：MeloTTS 中文（myshell-ai，PyTorch，MIT）+ LingoFuse 服务 + Pascal 客户端与 CLI 演示 + 自适应 WebUI / 移动端网页演示 + 文本文件批量合成演示。**

zTTS 系列把每个 TTS 后端拆分为各自可下载、可运行、独立发布的开源仓库。本项目是该系列的第 2 个项目：`zTTS-MeloTTS`。它只包含 MeloTTS 中文后端，并从专用 ModelScope 仓库 `PassByYou888/tts-lf-melotts` 下载模型权重与离线 BERT 模型，不依赖任何多引擎套件。

---

## 亮点

- **单引擎 Python 服务**：`tts_lf_service.py` 暴露 LingoFuse App `TTS`（端点 `ipc:tts`），且只注册 `melotts` 一个引擎。模型加载与合成实现在 `src/ttslf/workers/melotts.py`。
- **MeloTTS 中文（PyTorch）**：女声 `ZH`，44.1 kHz。默认使用 CPU 推理，也支持 GPU（CUDA）推理，两种模式均已在 Windows x64 上测试。
- **随仓内置上游源码**：`engines/MeloTTS/`（myshell-ai/MeloTTS，MIT，90 个文件）随仓提供，无需联网克隆。`melo/text/__init__.py` 中有一处面向 Windows 的小改动：按语言惰性导入 BERT 模块。
- **独立模型下载器**：`download_models.py` 只用 Python 标准库，从 `PassByYou888/tts-lf-melotts` 下载 2 个模型组（共 8 个文件）：MeloTTS 中文（198.1 MB）与 `bert-base-multilingual-uncased`（1.3 GB）。支持大小校验、SHA256 校验与 `.part` 断点续传。
- **Pascal 客户端与 CLI 演示（1511）**：客户端单元在 `clients/pascal/`；`demos/pascal/_1511_ZTTS_MeloTTS_CLI/ztTTS_MeloTTS_demo_cli.lpr` 由 `TTSPascal_Demo` 复制并改造为单后端、10 项检查的自检。
- **自适应 WebUI / 移动端网页演示（1512）**：`demos/web/_1512_ZTTS_MeloTTS_WebUI/` 让桌面与手机浏览器通过 LingoFuse HTTP Bridge（`POST /TTS/tts.synthesize`）提交文本、试听结果并下载 WAV 文件。
- **文本文件批量合成演示（1513）**：`demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/` 读取 `.txt` 文件，逐段合成，写出带编号的 WAV 文件、`manifest.json` 以及带音频播放器的浏览器可直接打开的 `report.html`。
- **已在 Windows x64 验证**：FPC 3.2.2 构建成功；Pascal 演示报告 `10/10 PASS`；服务自检在 CPU 与 CUDA 上均通过（`ok=true`）；WebUI 与文件批量演示都能合成真实音频；模型校验报告 `2/2` 模型组（8/8 文件）。

---

## CPU 和 GPU 都能跑吗？

- **CPU：可以，而且是默认。** `config/service.json` 中 `device` 默认为 `cpu`，只装 CPU 版 PyTorch wheel 即可。CPU 自检以 `ok=true` 通过；RTF 大致在 0.7-2.5 之间，取决于文本长度与预热情况。
- **GPU：可以，且已验证。** worker 会把 `device` 传给 `melo.api.TTS(..., device=...)`，设为 `cuda` 或 `cuda:0` 即可。在 Windows x64 的 CUDA 环境下安装 `torch 2.6.0+cu124`，`torch.cuda.is_available()` 为 `True`。同一句短测试文本在 GPU 与 CPU 上都能通过；在老显卡和短句上 GPU 加速有限，因此默认仍是 CPU。较新的 GPU 或大批量时请使用 `cuda`。
- 安装步骤、依赖分组与故障排查见 [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md)。

---

## 模型从哪里下载？

- 专用 ModelScope 仓库：https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts
- 2 个模型组、8 个文件，约 1.55 GB：
  - `melotts-zh`：`checkpoint.pth`（207,770,124 字节）与 `config.json`（2,296 字节），存放在 `%TTS_LAB_ROOT%\models\melotts-zh\`。
  - `bert-base-multilingual-uncased`：`config.json`、`model.safetensors`、`pytorch_model.bin`、`tokenizer.json`、`tokenizer_config.json`、`vocab.txt`，存放在 `%TTS_LAB_ROOT%\models\bert-base-multilingual-uncased\`。
- 下载与校验：

```powershell
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
python scripts\download_models.py --hash          # 下载，支持 .part 续传与大小校验
python scripts\download_models.py --check --hash  # 仅校验本地大小与 SHA256
```

预期结果：`2 / 2 models complete, 0 missing files, 0 abnormal files`。模型权重不入 Git；`engines/MeloTTS` 为随仓上游源码（MIT）。模型来源与许可见 [`docs/MODELS.md`](docs/MODELS.md)。

---

## 快速开始（Windows x64）

### 1. 准备数据根目录

服务用 `TTS_LAB_ROOT` 作为数据根目录，存放模型、worker 虚拟环境与输出文件。未设置时默认为 `<仓库>\data`。下面的示例使用仓库内的 `data` 文件夹：

```powershell
cd <repository>
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
```

### 2. 下载并校验模型

```powershell
python scripts\download_models.py --hash
python scripts\download_models.py --check --hash
```

如果已有数据根目录里已有模型，把 `TTS_LAB_ROOT` 指向该根目录并运行 `--check --hash` 即可。

### 3. 准备 worker 的 Python 3.11 环境

```powershell
<Python>\python.exe -m venv "%TTS_LAB_ROOT%\envs\torchbase"
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt
```

`config\service.json` 中引擎的 `python` 默认为 `${TTS_LAB_ROOT}\envs\torchbase\Scripts\python.exe`；虚拟环境放在别处时请自行修改。MeloTTS 源码路径为 `${REPO_ROOT}\engines\MeloTTS`，无需另行克隆。

### 4. 启动服务并运行自检

控制进程只需要 Python 标准库（已用 Python 3.14.7 测试）：

```powershell
python -X utf8 tts_lf_service.py --engines
python -X utf8 tts_lf_service.py --selftest --engine melotts --text "Hello from zTTS-MeloTTS."
# 常驻服务：注册 LingoFuse App TTS / 端点 ipc:tts
python -X utf8 tts_lf_service.py --endpoint ipc:tts
# 或使用辅助脚本
powershell -ExecutionPolicy Bypass -File scripts\start_service.ps1 -Foreground
```

### 5. 启动 LingoFuse HTTP Bridge（WebUI 与文件批量演示需要）

```powershell
python -m pip install flask requests
python -X utf8 vendor\lingofuse\bridge.py --endpoint ipc:tts --app TTS --port 8081 --timeout 300000 --no-precheck
```

Bridge 会把 HTTP 的 `POST /TTS/tts.synthesize` 转换为对 App `TTS`（`ipc:tts`）的 LingoFuse Call。

### 6. 一条命令启动 WebUI / 移动端网页演示（服务 + Bridge + Web 服务器）

```powershell
$env:TTS_LAB_ROOT = '<data-root>'
$env:TTS_LF_PYTHON = '<Python>\python.exe'
powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1
```

- 在电脑上打开 `http://127.0.0.1:8091/`；手机连同一个 Wi-Fi 后，打开脚本打印的 `http://<PC-LAN-IP>:8091/` 地址。
- 停止：在同一条命令后加 `-Stop`。
- 默认 Web 端口为 8091，以避免与 8090 上的服务冲突。可用 `-WebPort` 或 `-BridgePort` 修改。

### 7. 运行文本文件批量演示

```powershell
python -X utf8 demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\text_file_demo.py `
  --file demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\sample_en.txt `
  --out-dir <data-root>\out\file_demo_1513 --title "zTTS-MeloTTS File Batch Demo"
```

在输出目录打开 `report.html` 即可试听并下载生成的文件。详见 [`demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/README.md`](demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/README.md)。

### 8. 准备 LingoFuse 原生 DLL 并构建 Pascal 演示

Pascal 演示需要 4 个 LingoFuse 原生 DLL（`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`），它们不随 Git 仓库分发：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source <lingofuse-root>\Binary
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
```

> Pascal Make：`.lpi` 工程由 `demos\pascal\pmmake.pms` 生成/校正；用 `pmmake demos\pascal\pmmake.pms --build --mode=Release` 构建（Z 核心单元须位于全局 FPC 路径上）。

构建需要 Lazarus 4.8 / FPC 3.2.2（`<Lazarus>\fpc\3.2.2\bin\x86_64-win64\fpc.exe`）、Z 核心 Pascal 单元（`<core-lib>` 或 `<workspace>\rootlink`）以及 LingoFuse Pascal 绑定（`<lingofuse-root>\pascal` 或 `<workspace>\rootlink\LingoFuse\pascal`）。完整构建说明见 [`docs/BUILD_AND_RUN.md`](docs/BUILD_AND_RUN.md)。

### 9. 运行 Pascal 演示

```powershell
$env:TTS_LF_PYTHON = '<Python>\python.exe'   # 可选：控制进程所用的 Python
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --auto
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --synth --engine=melotts --text="Hello, world."
```

`--auto` 会启动单引擎服务、执行 10 项检查并停止服务。结果写入 `demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI_result.json` 与 `_run.log`。预期结果：`RESULT: 10/10 PASS`（退出码 0）。

---

## 架构

```mermaid
flowchart LR
  P["Pascal CLI 1511"] -->|"LingoFuse ipc:tts (App TTS)"| S["tts_lf_service.py (Python 控制进程)"]
  W["WebUI 1512 (桌面 / 手机浏览器)"] --> H["serve_web_demo.py :8091"]
  F["文件批量 1513 (text_file_demo.py)"] -->|"POST /TTS/tts.synthesize"| B["LingoFuse HTTP Bridge :8081 (vendor/lingofuse/bridge.py)"]
  H -->|"POST /TTS/tts.synthesize"| B
  B --> S
  S --> C["worker melotts.py (torchbase 虚拟环境 + PyTorch，默认 CPU / 可选 CUDA)"]
  C --> D["engines/MeloTTS (随仓上游源码)"]
  C --> E["models/melotts-zh + bert-base-multilingual-uncased"]
  C --> O["44.1 kHz WAV 输出"]
```

---

## 仓库结构

- `tts_lf_service.py`：服务入口（`--info`、`--engines`、`--selftest --engine melotts`、常驻服务）。
- `src/ttslf/`：服务配置、引擎管理、LingoFuse 传输、协议，以及唯一的 worker `workers/melotts.py`。
- `engines/MeloTTS/`：随仓的 myshell-ai/MeloTTS 上游源码（MIT，90 个文件，含 BERT 惰性导入改动）。
- `config/models.json`：`melotts-zh` 与 `bert-base-multilingual-uncased` 的模型清单（8 个文件、大小、SHA256，来源 `PassByYou888/tts-lf-melotts`）。
- `config/service.json`：单一 `melotts` 引擎的服务配置（`device` 默认 `cpu`；GPU 设为 `cuda`）。
- `download_models.py`、`scripts/download_models.py`：模型下载器与校验器。
- `vendor/lingofuse/`：LingoFuse Python 绑定与 HTTP Bridge（MIT；供服务与 WebUI 调用原生 DLL）。
- `clients/pascal/`：Pascal 客户端单元（`TTS.Client.pas`、`TTS.Service.Manager.pas` 等相关单元及 LingoFuse 绑定）。
- `demos/pascal/_1511_ZTTS_MeloTTS_CLI/`：Pascal CLI 演示源码；构建产物放在 `demos/pascal/Binary/`（可执行文件与 DLL 被 Git 忽略）。
- `demos/web/_1512_ZTTS_MeloTTS_WebUI/`：自适应 WebUI / 移动端网页演示（`index.html`、`serve_web_demo.py`、`start_web_demo.ps1`）。
- `demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/`：文本文件批量演示（`text_file_demo.py`、`sample_en.txt`）。
- `demos/screenshots/`：真实运行截图（JPG，嵌在本 README 末尾）。
- `source-data/`：真实运行证据（Pascal 演示结果、CPU/GPU 自检证据、下载校验日志）。
- `docs/`：依赖、模型、演示、构建/运行与 API 文档。
- `LICENSES/`、`THIRD_PARTY_NOTICES.md`、`LICENSE`：许可与第三方声明。

---

## 验证结果

- **Pascal 演示**：`RESULT: 10/10 PASS`（退出码 0）。覆盖 `service_ready`、`client_connect`、`info`、`list_engines`、`list_voices_melotts`、`synth_melotts`、`error_unknown_engine`、`error_empty_text`、`workers_ready` 与 `service_stopped`。最近一次运行的时长、合成耗时与 RTF 记录在 `source-data/demo/_1511_ZTTS_MeloTTS_CLI_result.json`。
- **服务自检（CPU）**：以 `ok=true` 通过，写出 44.1 kHz 单声道 WAV。确切指标记录在 `source-data/demo/selftest_cpu_20261222.json`。
- **服务自检（CUDA）**：`device=cuda` 时以 `ok=true` 通过。确切指标记录在 `source-data/demo/selftest_gpu_20261222.json`。
- **WebUI 演示**：`/api/health` 返回 `ok=true`；桌面与窄屏请求都能合成真实 WAV 文件，并在页面上报告时长、合成耗时、RTF 与文件大小。
- **文件批量演示**：把样例文本文件的所有段落合成完毕，写出带编号的 WAV 文件、`manifest.json` 与 `report.html`。
- **模型校验**：`download_models.py --dest <data-root> --check --hash` 校验两个模型组（共 8 个文件：`melotts-zh` 2 个文件 198.1 MB；`bert-base-multilingual-uncased` 6 个文件 1.3 GB）。

---

## 模型与上游

- 模型：MeloTTS 中文（`myshell-ai/MeloTTS-Chinese`，MIT）与 `bert-base-multilingual-uncased`（Apache-2.0）。上游代码：https://github.com/myshell-ai/MeloTTS 。
- 专用 ModelScope 仓库：https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts （本仓库的默认下载源；作为便捷镜像收集，不对第三方权重主张新版权）。
- 本仓库由 TTS-LF 0.1.0 的单后端运行时部分拆分而来，只保留 MeloTTS 所需的服务、worker、随仓上游源码、模型清单与配置。Pascal 演示源码由作者的 `TTSPascal_Demo` 复制并适配为单后端；WebUI 与文件批量演示为本仓库新增。

---

## Lazarus GUI 演示（8 个，各有独立展示主题）

除 CLI 自检外，本仓库还在 **Melo Theatre** 主题下提供 8 个 Lazarus + FPC（LCL）原生 Windows GUI 演示，全部使用同一个 LingoFuse `TTS` / `ipc:tts` 端点：

- `_1605_ZTTS_MeloTTS_Studio`（Bilingual Stage Desk）：单句语音工作台
- `_1606_ZTTS_MeloTTS_Presets`（Playbill Presets）：场景预设卡组
- `_1607_ZTTS_MeloTTS_Batch`（Rehearsal Queue）：批量朗读队列
- `_1608_ZTTS_MeloTTS_Voices`（Casting Call）：音色试听室
- `_1609_ZTTS_MeloTTS_Diag`（Stage Monitor）：引擎健康站
- `_1643_ZTTS_MeloTTS_Story`（Act Storyboard）：分镜串联器
- `_1644_ZTTS_MeloTTS_Duel`（Bilingual Duel）：A/B 音色对决
- `_1645_ZTTS_MeloTTS_ScriptMaker`（Playbill Writer）：脚本构建器

每个窗体都是真实的 `.lfm` 设计文件与 `.pas` 事件/业务代码成对实现（不在代码里批量创建标准控件），正文不小于 12pt，窗口顶部写明用途与具体点击路径。每个程序支持 `--auto` 与 `--shot`。点击路径、运行/构建命令见 `demos/pascal/README.md`，编号台账见 `demos/pascal/LEDGER.md`。

## 已知范围

- 仅在 Windows x64 测试；Linux、macOS 与 ARM 未验证。
- 只包含 MeloTTS 中文（PyTorch）后端；不包含其他 TTS 引擎。
- 桌面 GUI 以 8 个 Lazarus + FPC（LCL）程序提供（5 个核心工作台 + 3 个展示角色），位于 `demos/pascal/`；此外还提供 Pascal CLI 演示、面向桌面/手机浏览器的自适应 WebUI 与文本文件批量演示。
- 默认使用 CPU 推理。GPU（CUDA 12.4 wheel + NVIDIA GPU）也已验证；采样的随机性会使时长与 RTF 略有波动。
- 模型权重与 LingoFuse 原生 DLL 不通过 Git 分发。`engines/MeloTTS` 为 MIT 许可的随仓上游源码。

---

## 文档

- [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md)：依赖、CPU/GPU 支持、安装与故障排查。
- [`docs/MODELS.md`](docs/MODELS.md)：模型仓库、文件清单、SHA256、下载与离线 BERT。
- [`docs/DEMOS.md`](docs/DEMOS.md)：演示 1511、1512、1513 的架构、启动与验证。
- [`docs/BUILD_AND_RUN.md`](docs/BUILD_AND_RUN.md)：从零构建、启动服务、编译并运行 Pascal 演示。
- [`docs/API.md`](docs/API.md)：LingoFuse API 与 HTTP Bridge 路由。
- [`PLATFORM_COMPATIBILITY.md`](PLATFORM_COMPATIBILITY.md)：已验证的平台与编译器范围。

---

## 许可

- 本仓库原创代码与文档：Apache-2.0，见 `LICENSE`。
- 第三方源码、模型权重与依赖许可：见 `THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。

---

## Python 依赖

本项目使用三个相互独立的 Python 环境，请不要合并成一个环境。

1. **控制进程与工具**（`tts_lf_service.py`、`download_models.py`、`src/ttslf/`）：Python 3.10+（已用 3.14.7 测试），标准库加随仓的 `vendor/lingofuse` 绑定，无需第三方包。
2. **MeloTTS worker 推理环境**（`src/ttslf/workers/melotts.py`）：Python 3.11（已用 3.11.18 测试）。先安装 `torch==2.6.0` 与 `torchaudio==2.6.0`，再安装 `requirements/engine-melotts-py311.txt` 中锁定的 97 个包：
   - 文本与多语言前端：`transformers==4.27.4`、`tokenizers==0.13.3`、`cn2an==0.5.24`、`pypinyin==0.56.0`、`jieba==0.42.1`、`g2p-en==2.1.0`、`eng_to_ipa==0.0.2`、`fugashi==1.3.0`、`unidic-lite==1.0.8`、`mecab-python3==1.0.9`、`langid==1.1.6`、`num2words==0.5.14` 及相关包。
   - 音频 IO 与重采样：`soundfile==0.14.0`、`librosa==0.9.1`、`pydub==0.25.1`、`resampy==0.4.3`、`scipy==1.17.1`、`numpy==2.4.6`、`numba==0.68.1` 及相关包。
   - 模型/缓存辅助：`huggingface_hub==0.36.2`、`cached_path==1.8.10`、`requests==2.34.2` 及相关包。
   - `engines/MeloTTS` 已随仓提供，**不需要 `pip install melo`**。BERT 从本地目录加载，运行时从不访问 HuggingFace。
3. **LingoFuse HTTP Bridge 与可选演示**：在控制进程所用的 Python 中安装 `flask` 与 `requests`（已用 Flask 3.1.3 与 requests 2.34.2 测试）。`serve_web_demo.py` 与 `text_file_demo.py` 本身只用标准库。Pascal 演示不需要 Flask 或 requests。

CPU 与 GPU worker 的安装命令：

```powershell
# CPU worker（默认；建议先跑这个）
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt

# GPU worker（CUDA 12.4 wheel；随后把 config\service.json 的 "device" 设为 "cuda"）
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cu124
```

---

## 技术体系构成

按源码文件归类：

- 音频编解码与语音体系（S16）
- 跨语言 RPC 与分布式体系（S07）
- AI 体系（S17）

---

## 代码量统计

- 代码行（非空、非注释）：33,103 行
- 物理行：42,118 行
- 代码文件：130 个
- 语言构成：Python 27,281 行（82.4%）；Pascal 5,182 行（15.7%）；HTML/CSS 383 行（1.2%）；Shell/Bat/PS 257 行（0.8%）
- 统计口径：代码行为非空且非注释行，不统计二进制、窗体与工程描述文件。

---

## AI 重生成成本假设估算

> 说明：本仓库代码不一定是全部由 AI 生成，很多可能由人工编写；以下仅为“如果本项目全部代码由 AI 从零重新生成”的假设性估算，不代表实际发生费用。价格按 2026 年 12 月 API 标价（1 美元 ≈ 7.1 元人民币）；假设白天工作（不使用 DeepSeek 夜间空闲折扣），按统计学估算，平均每个项目会失败 3 次以上；这里按 3 次失败保守计算（1 次成功 + 3 次失败重试，共 4 次尝试），每轮尝试按源码 token 的输入 5 倍、输出 2 倍计算，不含缓存与 Batch 折扣。
>
> 所有项目都不是凭空造出来的，而是在反反复复的失败、跌倒与重试中不断尝试做出来的，这也是 AI 智能体开发项目的常态。在智能体与 AI 时代普及之前，作者经常推翻自己的设计与架构；每一次推翻都是一次进步，每一次推翻也都是从头再来。大家可以从 ZServer4D，以及从 ZNet 到 ZNetV2 等项目的演进中看到这种蛛丝马迹。

- 源码规模：约 464,188 tokens（按 3.34 字符/token 抽样换算）
- 假设 token 消耗：输入约 9,283,760 tokens、输出约 3,713,504 tokens
- DeepSeek（deepseek-v4-pro 白天价）：约 ¥184（$25.89）
- Claude（Claude Sonnet 5.5/5.6）：约 ¥395（$55.70）
- GPT（GPT-6.2 Sol）：约 ¥395（$55.70）

---

## 演示截图

### 1511 · Pascal CLI 自检（`10/10 PASS`）

![Pascal CLI 10/10 全部通过](demos/screenshots/1511_pascal_cli.jpg)

### 1512 · WebUI 桌面端（LingoFuse HTTP Bridge 转发至 ipc:tts）

![WebUI 桌面端](demos/screenshots/1512_webui_desktop.jpg)

### 1512 · WebUI 窄屏 / 移动端布局

![WebUI 移动端](demos/screenshots/1512_webui_mobile.jpg)

### 1513 · 文本文件批量报告（`report.html`）

![文件批量报告](demos/screenshots/1513_file_batch.jpg)

---

## 关于作者

**老张（QQ: 600585）** — 独立开发者（PassByYou888），长期维护 Z 系开源项目。项目与反馈：<https://github.com/PassByYou888>。

<!-- ZMODELS:START -->
## 可用大模型（ModelScope PassByYou888）

本项目的本地大模型由 [PassByYou888](https://www.modelscope.cn/organization/PassByYou888) 托管在 ModelScope，共 4 个适用模型；每个模型在本项目中的作用、原始发源地（上游）、许可与下载命令见 [MODELS.md](MODELS.md)，网站存档见 [zpascal.net/models.html](https://zpascal.net/models.html)。

适用模型：`moss-tts-nano-100m`、`vibevoice-1.5b`、`moss-ttsd-v0.5`、`step-audio-tts-3b`
<!-- ZMODELS:END -->
