# zTTS-MeloTTS

**独立单后端文本转语音（TTS）项目：MeloTTS 中文模型（myshell-ai，PyTorch，MIT）+ LingoFuse 服务 + Pascal 客户端与命令行 Demo。**

zTTS 系列把每个 TTS 后端拆成一个可独立下载、独立运行、独立发布的开源项目。本仓库是系列第 2 个：`zTTS-MeloTTS`，只包含 MeloTTS 中文一个后端，默认从独立 ModelScope 仓库 `PassByYou888/tts-lf-melotts` 下载模型与离线 BERT，不依赖多引擎合集。

## 功能概览

- 单引擎 Python 服务：`tts_lf_service.py` 通过 LingoFuse 暴露 App `TTS`（端点 `ipc:tts`），只注册 `melotts` 一个引擎，模型加载与合成都由 `src/ttslf/workers/melotts.py` 完成。
- MeloTTS 中文（PyTorch）：中文女声 `ZH`，44.1 kHz；默认 CPU 推理（P40 GPU 实测反而更慢）；离线 BERT 通过本地目录映射，不访问 HuggingFace。
- 随仓内置上游源码：`engines/MeloTTS/`（myshell-ai/MeloTTS，MIT，90 文件）随 Git 分发，无需联网克隆；仅在 `melo/text/__init__.py` 做了按语言按需导入 BERT 模块的 Windows 兼容精简。
- 独立模型下载器：`download_models.py`（仅 Python 标准库）按 `config/models.json` 从 `PassByYou888/tts-lf-melotts` 下载 2 组模型共 8 个文件（MeloTTS 中文 198.1 MB + `bert-base-multilingual-uncased` 1.3 GB），支持大小校验、SHA256 校验与 `.part` 断点续传。
- Pascal 客户端与命令行 Demo：`clients/pascal/` 为客户端单元，`demos/pascal/_1511_ZTTS_MeloTTS_CLI/ztTTS_MeloTTS_demo_cli.lpr` 复制自 `TTSPascal_Demo` 的 Pascal 命令行示例并改编为单后端 10 项自检。
- 实测验证：Windows x64 上 FPC 3.2.2 编译通过；`_1511_ZTTS_MeloTTS_CLI.exe --auto` 在 AIBASE5 上 10/10 PASS；`download_models.py --check --hash` 2/2 模型完整（8/8 文件）。

## 架构

```mermaid
flowchart LR
  A["Pascal Demo (_1511_ZTTS_MeloTTS_CLI.exe)"] -->|"LingoFuse ipc:tts (App TTS)"| B["tts_lf_service.py (Python 控制进程)"]
  B --> C["worker: melotts.py (torchbase venv + PyTorch, CPU)"]
  C --> D["engines/MeloTTS (随仓上游源码)"]
  C --> E["data/models/melotts-zh + bert-base-multilingual-uncased"]
  E --> F["WAV 输出 (out/pascal_melotts_demo.wav)"]
```

## 目录结构

- `tts_lf_service.py`：服务入口（`--info`、`--engines`、`--selftest --engine melotts`、常驻服务）。
- `src/ttslf/`：服务配置、引擎管理、LingoFuse 传输、协议与唯一 worker `workers/melotts.py`。
- `engines/MeloTTS/`：随仓内置的 myshell-ai/MeloTTS 上游源码（MIT，含按语言按需导入 BERT 的本地精简）。
- `config/models.json`：2 组模型清单（`melotts-zh` 与 `bert-base-multilingual-uncased`，共 8 个文件，大小与 SHA256，来源 `PassByYou888/tts-lf-melotts`）。
- `config/service.json`：唯一引擎 `melotts` 的服务配置。
- `download_models.py`、`scripts/download_models.py`：模型下载与校验。
- `vendor/lingofuse/`：LingoFuse Python 绑定（MIT，供服务进程调用原生 DLL）。
- `clients/pascal/`：Pascal 客户端单元（`TTS.Client.pas`、`TTS.Service.Manager.pas` 等 7 个单元与 LingoFuse 绑定）。
- `demos/pascal/_1511_ZTTS_MeloTTS_CLI/`：复制自 `TTSPascal_Demo` 并改编的 Pascal 命令行 Demo 源码。
- `demos/pascal/Binary/`：编译产物与运行日志（exe、dll 由 `.gitignore` 忽略，结果 JSON/日志/WAV 存入 `source-data/demo/`）。
- `source-data/`：真实运行的证据（Pascal Demo 结果、下载校验日志）。
- `docs/`：使用说明与接口文档。
- `LICENSES/`、`THIRD_PARTY_NOTICES.md`、`LICENSE`：许可证与第三方声明。

## 快速开始（Windows x64）

### 1. 准备数据根目录

服务端用 `TTS_LAB_ROOT` 指定数据根目录（模型、worker venv、输出目录都在它下面）。不设置时默认是 `<仓库>\data`。下面以仓库内 `data` 为例：

```powershell
cd <仓库目录>
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
```

### 2. 下载并校验模型（默认独立 ModelScope 仓库）

```powershell
python scripts\download_models.py --hash
python scripts\download_models.py --check --hash
```

预期：`模型完整 2 / 2，缺失文件 0，异常文件 0`；模型落在 `%TTS_LAB_ROOT%\models\melotts-zh` 与 `%TTS_LAB_ROOT%\models\bert-base-multilingual-uncased`。如果已有模型（例如作者机器 `D:\TTS_Lab`），可直接把 `TTS_LAB_ROOT` 指向已有数据根后 `--check --hash`。

### 3. 准备 worker 的 Python 3.11 环境

```powershell
python -m venv "%TTS_LAB_ROOT%\envs\torchbase"
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt
```

`config\service.json` 里该引擎的 `python` 默认指向 `${TTS_LAB_ROOT}\envs\torchbase\Scripts\python.exe`，也可自行修改；MeloTTS 源码路径为 `${REPO_ROOT}\engines\MeloTTS`，无需另行克隆。

### 4. 运行服务自检

控制进程只需要 Python 标准库（实测 Python 3.14.7）：

```powershell
python -X utf8 tts_lf_service.py --engines
python -X utf8 tts_lf_service.py --selftest --engine melotts --text "你好，这里是 zTTS-MeloTTS 单后端语音服务的合成自检。"
```

### 5. 准备 LingoFuse 原生 DLL 并编译 Pascal Demo

Pascal 端需要 4 个 LingoFuse 原生 DLL（`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`），不随 Git 仓库分发：

```powershell
powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source X:\LingoFuse\Binary
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
```

编译需要 Lazarus 4.8 / FPC 3.2.2（`C:\lazarus\fpc\3.2.2\bin\x86_64-win64\fpc.exe`）、Z 系核心库 Pascal 单元（`X:\` 或 `C:\zc\rootlink`）以及 LingoFuse Pascal 绑定（`X:\LingoFuse\pascal` 或 `C:\zc\rootlink\LingoFuse\pascal`）。

### 6. 运行 Pascal Demo

```powershell
$env:TTS_LF_PYTHON = 'C:\Python314\python.exe'   # 可选：控制进程 Python，默认会尝试 C:\Python314\python.exe 等
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --auto
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --synth --engine=melotts --text="你好，世界"
```

`--auto` 自动拉起单引擎服务、执行 10 项检查并停止服务，结果写入 `demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI_result.json` 与 `_run.log`。本次交付实测输出：`RESULT: 10/10 PASS`（exit 0）。

## 实测记录（2026-12-22，AIBASE5，Windows x64 + Tesla P40 24GB 环境，CPU 跑 MeloTTS）

- Pascal Demo 10/10 PASS：`service_ready`、`client_connect`、`info`、`list_engines`、`list_voices_melotts`、`synth_melotts`、`error_unknown_engine`、`error_empty_text`、`workers_ready`、`service_stopped`。
- 服务自检：示例文本合成 4.822 秒 WAV（44.1 kHz，425,318 字节），合成耗时 9.146 秒，RTF 1.897。
- Pascal Demo 合成：默认中文语音 `ZH`，示例文本合成 6.819 秒 WAV（44.1 kHz，601,446 字节），合成耗时 10.642 秒，RTF 1.561。
- 模型校验：`download_models.py --dest D:\TTS_Lab --check --hash` 返回 2/2 模型完整（`melotts-zh` 2 文件 198.1 MB，`bert-base-multilingual-uncased` 6 文件 1.3 GB）；8/8 文件 ModelScope URL 可达。
- 证据文件：`source-data/demo/_1511_ZTTS_MeloTTS_CLI_result.json`、`source-data/demo/_1511_ZTTS_MeloTTS_CLI_run.log`、`source-data/demo/pascal_melotts_demo.wav`、`source-data/download_test.log`。

## 模型与上游

- 模型：MeloTTS 中文（myshell-ai/MeloTTS-Chinese，MIT）+ `bert-base-multilingual-uncased`（Apache-2.0）；上游代码 https://github.com/myshell-ai/MeloTTS 。
- 独立 ModelScope 仓库：https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts （本仓库默认下载源；仅作收集与国内镜像，不主张对第三方模型权重的新增版权）。
- 本仓库由 TTS-LF 的单后端运行部件拆分而来（TTS-LF 版本 0.1.0），仅保留 MeloTTS 所需服务、worker、随仓上游源码、模型清单与配置；Pascal Demo 源码复制自作者的 `TTSPascal_Demo` 并按单后端改写。

## 已知范围

- 仅 Windows x64 上实测；Linux/macOS/ARM 未验证。
- 仅 MeloTTS 中文（PyTorch CPU）一个后端；不包含其它 TTS 引擎。
- 无图形界面；Demo 为命令行程序，没有 GUI 截图。
- 本项目不随 Git 分发模型权重和 LingoFuse 原生 DLL；`engines/MeloTTS` 为随仓上游源码（MIT）。

## 许可证

- 本仓库自有代码与文档：Apache-2.0，见 `LICENSE`。
- 第三方源码、模型权重与依赖许可：见 `THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。
