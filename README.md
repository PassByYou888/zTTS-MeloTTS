# zTTS-MeloTTS

> **Z 系开源项目导航**：本项目属于 Z 系开源生态。项目入口 [zpascal.net/capabilities.html?cat=voice](https://zpascal.net/capabilities.html?cat=voice) · 能力与下载总览 [zpascal.net](https://zpascal.net/) · 桌面工作台 [Z-Studio](https://zpascal.net/zstudio.html) · 开源主页 [GitHub @PassByYou888](https://github.com/PassByYou888) · 问题反馈 [Issues](https://github.com/PassByYou888/zTTS-MeloTTS/issues)


> **Development philosophy: human-centered, AI-assisted.** All of Lao Zhang's projects follow this principle: without AI, people can still competently take over and continue the existing development. For example, you can take a repository's code and carry on development completely independently of AI, relying on the source code, documentation and standard engineering workflows; AI is a force that accelerates development, not a barrier to taking over a project.

**Standalone single-backend text-to-speech (TTS) project: MeloTTS Chinese (myshell-ai, PyTorch, MIT) + LingoFuse service + Pascal client and CLI demo + responsive WebUI / mobile web demo + text-file batch synthesis demo.**

The zTTS series splits every TTS backend into its own downloadable, runnable, independently published open-source repository. This is project 2 of the series: `zTTS-MeloTTS`. It contains only the MeloTTS Chinese backend and downloads its model weights and offline BERT model from the dedicated ModelScope repository `PassByYou888/tts-lf-melotts`. It does not depend on a multi-engine bundle.

---

## Highlights

- **Single-engine Python service:** `tts_lf_service.py` exposes LingoFuse App `TTS` (endpoint `ipc:tts`) and registers only the `melotts` engine. Model loading and synthesis are implemented in `src/ttslf/workers/melotts.py`.
- **MeloTTS Chinese (PyTorch):** female voice `ZH`, 44.1 kHz. CPU inference is the default; GPU (CUDA) inference is also supported. Both modes have been tested on Windows x64.
- **Vendored upstream source:** `engines/MeloTTS/` (myshell-ai/MeloTTS, MIT, 90 files) is shipped with the repository and does not require a network clone. A small Windows-friendly change in `melo/text/__init__.py` imports BERT modules lazily by language.
- **Standalone model downloader:** `download_models.py` uses only the Python standard library and downloads 2 model groups (8 files in total) from `PassByYou888/tts-lf-melotts`: MeloTTS Chinese (198.1 MB) and `bert-base-multilingual-uncased` (1.3 GB). It supports size checks, SHA256 checks, and `.part` resume.
- **Pascal client and CLI demo (1511):** client units live in `clients/pascal/`; `demos/pascal/_1511_ZTTS_MeloTTS_CLI/ztTTS_MeloTTS_demo_cli.lpr` was copied from `TTSPascal_Demo` and adapted into a single-backend, 10-check self-test.
- **Responsive WebUI / mobile web demo (1512):** `demos/web/_1512_ZTTS_MeloTTS_WebUI/` lets desktop and mobile browsers submit text through the LingoFuse HTTP Bridge (`POST /TTS/tts.synthesize`), play the result, and download a WAV file.
- **Text-file batch synthesis demo (1513):** `demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/` reads a `.txt` file, synthesizes each paragraph, and writes numbered WAV files, `manifest.json`, and a browser-ready `report.html` with audio players.
- **Verified on Windows x64:** FPC 3.2.2 build succeeds; the Pascal demo reports `10/10 PASS`; service self-tests pass on both CPU and CUDA (`ok=true`); WebUI and file-batch demos synthesize real audio; model verification reports `2/2` model groups (8/8 files).

---

## Can it run on CPU and GPU?

- **CPU: yes, and it is the default.** `config/service.json` ships with `device` set to `cpu`. A CPU-only PyTorch wheel is sufficient. CPU self-tests pass with `ok=true`; RTF is roughly 0.7-2.5 depending on text length and warm-up.
- **GPU: yes, and it has been verified.** The worker passes `device` to `melo.api.TTS(..., device=...)`; set it to `cuda` or `cuda:0`. On a Windows x64 CUDA environment with `torch 2.6.0+cu124`, `torch.cuda.is_available()` is `True`. For the same short test sentence, GPU and CPU both pass; GPU speedup is modest on older cards and short sentences, so CPU remains the default. Use `cuda` on newer GPUs or for long batches.
- For installation steps, dependency groups, and troubleshooting, see [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md).

---

## Where are the models downloaded from?

- Dedicated ModelScope repository: https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts
- Two model groups, eight files, about 1.55 GB:
  - `melotts-zh`: `checkpoint.pth` (207,770,124 bytes) and `config.json` (2,296 bytes), stored under `%TTS_LAB_ROOT%\models\melotts-zh\`.
  - `bert-base-multilingual-uncased`: `config.json`, `model.safetensors`, `pytorch_model.bin`, `tokenizer.json`, `tokenizer_config.json`, and `vocab.txt`, stored under `%TTS_LAB_ROOT%\models\bert-base-multilingual-uncased\`.
- Download and verify:

```powershell
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
python scripts\download_models.py --hash          # download with .part resume and size checks
python scripts\download_models.py --check --hash  # verify local sizes and SHA256 only
```

Expected result: `2 / 2 models complete, 0 missing files, 0 abnormal files`. Model weights are not committed to Git; `engines/MeloTTS` is vendored upstream source (MIT). See [`docs/MODELS.md`](docs/MODELS.md) for model sources and licenses.

---

## Quick start (Windows x64)

### 1. Prepare the data root

The service uses `TTS_LAB_ROOT` as its data root for models, the worker virtual environment, and output files. If it is not set, the default is `<repository>\data`. The examples below use a `data` folder inside the repository:

```powershell
cd <repository>
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
```

### 2. Download and verify the models

```powershell
python scripts\download_models.py --hash
python scripts\download_models.py --check --hash
```

If models already exist in an existing data root, point `TTS_LAB_ROOT` at that root and run `--check --hash`.

### 3. Prepare the worker Python 3.11 environment

```powershell
<Python>\python.exe -m venv "%TTS_LAB_ROOT%\envs\torchbase"
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt
```

In `config\service.json`, the engine's `python` defaults to `${TTS_LAB_ROOT}\envs\torchbase\Scripts\python.exe`; change it if your virtual environment is elsewhere. The MeloTTS source path is `${REPO_ROOT}\engines\MeloTTS`, so no separate clone is required.

### 4. Start the service and run a self-test

The control process only needs the Python standard library (tested with Python 3.14.7):

```powershell
python -X utf8 tts_lf_service.py --engines
python -X utf8 tts_lf_service.py --selftest --engine melotts --text "Hello from zTTS-MeloTTS."
# Resident service: registers LingoFuse App TTS / endpoint ipc:tts
python -X utf8 tts_lf_service.py --endpoint ipc:tts
# Or use the helper script
powershell -ExecutionPolicy Bypass -File scripts\start_service.ps1 -Foreground
```

### 5. Start the LingoFuse HTTP Bridge (required by the WebUI and file-batch demos)

```powershell
python -m pip install flask requests
python -X utf8 vendor\lingofuse\bridge.py --endpoint ipc:tts --app TTS --port 8081 --timeout 300000 --no-precheck
```

The bridge translates HTTP `POST /TTS/tts.synthesize` into a LingoFuse Call to App `TTS` (`ipc:tts`).

### 6. Start the WebUI / mobile web demo in one command (service + bridge + web server)

```powershell
$env:TTS_LAB_ROOT = '<data-root>'
$env:TTS_LF_PYTHON = '<Python>\python.exe'
powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1
```

- On the PC, open `http://127.0.0.1:8091/`. On a phone connected to the same Wi-Fi network, open the `http://<PC-LAN-IP>:8091/` address printed by the script.
- Stop: append `-Stop` to the same command.
- The default web port is 8091 to avoid conflicts with services on 8090. Change it with `-WebPort` or `-BridgePort`.

### 7. Run the text-file batch demo

```powershell
python -X utf8 demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\text_file_demo.py `
  --file demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\sample_en.txt `
  --out-dir <data-root>\out\file_demo_1513 --title "zTTS-MeloTTS File Batch Demo"
```

Open `report.html` in the output directory to listen to and download the generated files. See [`demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/README.md`](demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/README.md).

### 8. Prepare LingoFuse native DLLs and build the Pascal demo

The Pascal demo requires four LingoFuse native DLLs (`LingoFuse64.dll`, `z_ipc_64.dll`, `mimalloc64.dll`, and `mimalloc-redirect.dll`). They are not distributed in the Git repository:

```powershell
powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source <lingofuse-root>\Binary
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
```

> Pascal Make: the .lpi project is generated/corrected by `demos\pascal\pmmake.pms`; build with `pmmake demos\pascal\pmmake.pms --build --mode=Release` (Z core units must be on the global FPC path).

Building requires Lazarus 4.8 / FPC 3.2.2 (`<Lazarus>\fpc\3.2.2\bin\x86_64-win64\fpc.exe`), the Z core Pascal units (`<core-lib>` or `<workspace>\rootlink`), and the LingoFuse Pascal bindings (`<lingofuse-root>\pascal` or `<workspace>\rootlink\LingoFuse\pascal`). See [`docs/BUILD_AND_RUN.md`](docs/BUILD_AND_RUN.md) for full build instructions.

### 9. Run the Pascal demo

```powershell
$env:TTS_LF_PYTHON = '<Python>\python.exe'   # optional: control-process Python
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --auto
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --synth --engine=melotts --text="Hello, world."
```

`--auto` starts the single-engine service, runs 10 checks, and stops the service. Results are written to `demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI_result.json` and `_run.log`. Expected result: `RESULT: 10/10 PASS` (exit 0).

---

## Architecture

```mermaid
flowchart LR
  P["Pascal CLI 1511"] -->|"LingoFuse ipc:tts (App TTS)"| S["tts_lf_service.py (Python control process)"]
  W["WebUI 1512 (desktop / mobile browser)"] --> H["serve_web_demo.py :8091"]
  F["File Batch 1513 (text_file_demo.py)"] -->|"POST /TTS/tts.synthesize"| B["LingoFuse HTTP Bridge :8081 (vendor/lingofuse/bridge.py)"]
  H -->|"POST /TTS/tts.synthesize"| B
  B --> S
  S --> C["worker melotts.py (torchbase venv + PyTorch, CPU default / CUDA optional)"]
  C --> D["engines/MeloTTS (vendored upstream source)"]
  C --> E["models/melotts-zh + bert-base-multilingual-uncased"]
  C --> O["44.1 kHz WAV output"]
```

---

## Repository layout

- `tts_lf_service.py`: service entry point (`--info`, `--engines`, `--selftest --engine melotts`, resident service).
- `src/ttslf/`: service config, engine manager, LingoFuse transport, protocol, and the single worker `workers/melotts.py`.
- `engines/MeloTTS/`: vendored myshell-ai/MeloTTS upstream source (MIT, 90 files, with the lazy BERT import tweak).
- `config/models.json`: model manifest for `melotts-zh` and `bert-base-multilingual-uncased` (8 files, sizes, SHA256, source `PassByYou888/tts-lf-melotts`).
- `config/service.json`: service config for the single `melotts` engine (`device` defaults to `cpu`; set `cuda` for GPU).
- `download_models.py`, `scripts/download_models.py`: model downloader and verifier.
- `vendor/lingofuse/`: LingoFuse Python binding and HTTP Bridge (MIT; used by the service and WebUI to call the native DLLs).
- `clients/pascal/`: Pascal client units (`TTS.Client.pas`, `TTS.Service.Manager.pas`, and related units, plus LingoFuse bindings).
- `demos/pascal/_1511_ZTTS_MeloTTS_CLI/`: Pascal CLI demo source; build output is placed in `demos/pascal/Binary/` (executables and DLLs are ignored by Git).
- `demos/web/_1512_ZTTS_MeloTTS_WebUI/`: responsive WebUI / mobile web demo (`index.html`, `serve_web_demo.py`, `start_web_demo.ps1`).
- `demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/`: text-file batch demo (`text_file_demo.py`, `sample_en.txt`).
- `demos/screenshots/`: real-run screenshots (JPG, embedded at the end of this README).
- `source-data/`: real-run evidence (Pascal demo results, CPU/GPU self-test evidence, download verification logs).
- `docs/`: dependency, model, demo, build/run, and API documentation.
- `LICENSES/`, `THIRD_PARTY_NOTICES.md`, `LICENSE`: licenses and third-party notices.

---

## Verified results

- **Pascal demo:** `RESULT: 10/10 PASS` (exit 0). It covers `service_ready`, `client_connect`, `info`, `list_engines`, `list_voices_melotts`, `synth_melotts`, `error_unknown_engine`, `error_empty_text`, `workers_ready`, and `service_stopped`. The exact duration, synthesis time, and RTF from the latest run are recorded in `source-data/demo/_1511_ZTTS_MeloTTS_CLI_result.json`.
- **Service self-test (CPU):** passes with `ok=true` and writes a 44.1 kHz mono WAV. Exact metrics are recorded in `source-data/demo/selftest_cpu_20261222.json`.
- **Service self-test (CUDA):** passes with `ok=true` when `device=cuda`. Exact metrics are recorded in `source-data/demo/selftest_gpu_20261222.json`.
- **WebUI demo:** `/api/health` returns `ok=true`; desktop and narrow-screen requests synthesize real WAV files and report duration, synthesis time, RTF, and file size in the page.
- **File-batch demo:** synthesizes all paragraphs from the sample text file and writes numbered WAV files, `manifest.json`, and `report.html`.
- **Model verification:** `download_models.py --dest <data-root> --check --hash` verifies both model groups (8 files total: `melotts-zh` 2 files at 198.1 MB; `bert-base-multilingual-uncased` 6 files at 1.3 GB).

---

## Models and upstream

- Model: MeloTTS Chinese (`myshell-ai/MeloTTS-Chinese`, MIT) and `bert-base-multilingual-uncased` (Apache-2.0). Upstream code: https://github.com/myshell-ai/MeloTTS .
- Dedicated ModelScope repository: https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts (the default download source for this repository; collected as a convenient mirror; no new copyright is claimed over third-party weights).
- This repository was split from the single-backend runtime portion of TTS-LF 0.1.0. It keeps only the service, worker, vendored upstream source, model manifest, and configuration needed by MeloTTS. The Pascal demo source was copied from the author's `TTSPascal_Demo` and adapted to a single backend. The WebUI and file-batch demos are new in this repository.

---

## Lazarus GUI demos (8, distinct showcase themes)

Besides the CLI self-test, this repository ships eight Lazarus + FPC (LCL) native Windows GUI demos under the **Melo Theatre** theme, all using the same LingoFuse `TTS` / `ipc:tts` endpoint:

- `_1605_ZTTS_MeloTTS_Studio` (Bilingual Stage Desk / 双语舞台工作台): Single-sentence voice workbench
- `_1606_ZTTS_MeloTTS_Presets` (Playbill Presets / 剧目预设柜): Scene preset deck
- `_1607_ZTTS_MeloTTS_Batch` (Rehearsal Queue / 排练台词队列): Batch reading queue
- `_1608_ZTTS_MeloTTS_Voices` (Casting Call / 演员试音间): Voice audition room
- `_1609_ZTTS_MeloTTS_Diag` (Stage Monitor / 舞台健康台): Engine health station
- `_1643_ZTTS_MeloTTS_Story` (Act Storyboard / 三幕剧分镜): Storyboard sequencer
- `_1644_ZTTS_MeloTTS_Duel` (Bilingual Duel / 双语声线对决): A/B voice duel
- `_1645_ZTTS_MeloTTS_ScriptMaker` (Playbill Writer / 剧场文案工坊): Script builder

Every form is a real `.lfm` design file paired with `.pas` event/business code (no batch creation of standard controls in code), body text >= 12pt, and purpose plus click path are printed at the top of each window. Each program supports `--auto` and `--shot`. See `demos/pascal/README.md` for click paths, run/build commands and `demos/pascal/LEDGER.md` for the id ledger.

## Known scope

- Tested on Windows x64 only; Linux, macOS, and ARM are not verified.
- Contains only the MeloTTS Chinese (PyTorch) backend; it does not include other TTS engines.
- Desktop GUIs are provided as eight Lazarus + FPC (LCL) programs (5 core workbenches + 3 showcase roles) in `demos/pascal/`; in addition, the repository provides a Pascal CLI demo, a responsive WebUI for desktop/mobile browsers, and a text-file batch demo.
- CPU inference is the default. GPU (CUDA 12.4 wheel + NVIDIA GPU) is also verified; sampling randomness may cause small variations in duration and RTF.
- Model weights and LingoFuse native DLLs are not distributed through Git. `engines/MeloTTS` is vendored upstream source under the MIT license.

---

## Documentation

- [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md): dependencies, CPU/GPU support, installation, and troubleshooting.
- [`docs/MODELS.md`](docs/MODELS.md): model repository, file list, SHA256 values, download, and offline BERT.
- [`docs/DEMOS.md`](docs/DEMOS.md): architecture, startup, and verification for the 1511, 1512, and 1513 demos.
- [`docs/BUILD_AND_RUN.md`](docs/BUILD_AND_RUN.md): building from scratch, starting the service, and compiling/running the Pascal demo.
- [`docs/API.md`](docs/API.md): LingoFuse API and HTTP Bridge routes.
- [`PLATFORM_COMPATIBILITY.md`](PLATFORM_COMPATIBILITY.md): verified platform and compiler scope.

---

## License

- Original code and documentation in this repository: Apache-2.0, see `LICENSE`.
- Third-party source, model weights, and dependency licenses: see `THIRD_PARTY_NOTICES.md` and `LICENSES/`.

---

## Python dependencies

The project uses three separate Python environments. Do not mix them into one environment.

1. **Control process and tools** (`tts_lf_service.py`, `download_models.py`, `src/ttslf/`): Python 3.10+ (tested with 3.14.7), standard library plus the vendored `vendor/lingofuse` binding. No third-party packages are required.
2. **MeloTTS worker inference environment** (`src/ttslf/workers/melotts.py`): Python 3.11 (tested with 3.11.18). Install `torch==2.6.0` and `torchaudio==2.6.0`, then install the 97 pinned packages in `requirements/engine-melotts-py311.txt`:
   - Text and multilingual frontend: `transformers==4.27.4`, `tokenizers==0.13.3`, `cn2an==0.5.24`, `pypinyin==0.56.0`, `jieba==0.42.1`, `g2p-en==2.1.0`, `eng_to_ipa==0.0.2`, `fugashi==1.3.0`, `unidic-lite==1.0.8`, `mecab-python3==1.0.9`, `langid==1.1.6`, `num2words==0.5.14`, and related packages.
   - Audio I/O and resampling: `soundfile==0.14.0`, `librosa==0.9.1`, `pydub==0.25.1`, `resampy==0.4.3`, `scipy==1.17.1`, `numpy==2.4.6`, `numba==0.68.1`, and related packages.
   - Model/cache helpers: `huggingface_hub==0.36.2`, `cached_path==1.8.10`, `requests==2.34.2`, and related packages.
   - `engines/MeloTTS` is already vendored; **`pip install melo` is not needed**. BERT is loaded from a local directory and never from HuggingFace at runtime.
3. **LingoFuse HTTP Bridge and optional demos:** install `flask` and `requests` in the control-process Python (tested with Flask 3.1.3 and requests 2.34.2). `serve_web_demo.py` and `text_file_demo.py` themselves use only the standard library. The Pascal demo does not need Flask or requests.

CPU and GPU worker installation commands:

```powershell
# CPU worker (default; recommended first)
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt

# GPU worker (CUDA 12.4 wheel; then set "device": "cuda" in config\service.json)
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cu124
```

---

## Technology Systems

Classified by source files:

- Audio Codec & Speech (S16)
- Cross-Language RPC & Distributed Systems (S07)
- AI (S17)

---

## Code Statistics

- Code lines (non-empty, non-comment): 33,103
- Physical lines: 42,118
- Code files: 130
- Language breakdown: Python 27,281 (82.4%); Pascal 5,182 (15.7%); HTML/CSS 383 (1.2%); Shell/Bat/PS 257 (0.8%)
- Counting rules: code lines are non-empty, non-comment lines; binaries and form/project descriptor files are excluded.

---

## Hypothetical AI Regeneration Cost Estimate

> Note: This repository was not necessarily written entirely by AI; much of the code may be human-written. The figures below are only a hypothetical budget for regenerating the entire codebase with AI from scratch, not actual expenses. Based on December 2026 API list prices (1 USD ≈ 7.1 CNY), assuming daytime work (no DeepSeek off-peak discount) and, based on statistical estimates, an average of 3 or more failed attempts per project; here we conservatively assume 3 failures (1 success + 3 failed retries = 4 attempts in total), with 5x source tokens for input and 2x for output per attempt, excluding caching and Batch discounts.
>
> No project is conjured out of thin air: every project is built through repeated failures, setbacks, and retries, which is the normal way an AI agent develops software. Before agents and the AI era became mainstream, the author also frequently overturned his own designs and architectures; each overturn was a step forward, and each overturn meant starting over from scratch. Traces of this evolution can be seen in projects such as ZServer4D and in the path from ZNet to ZNetV2.

- Source size: about 464,188 tokens (estimated at 3.34 characters/token)
- Estimated token consumption: about 9,283,760 input tokens, about 3,713,504 output tokens
- DeepSeek (deepseek-v4-pro daytime): about ¥184 ($25.89)
- Claude (Claude Sonnet 5.5/5.6): about ¥395 ($55.70)
- GPT (GPT-6.2 Sol): about ¥395 ($55.70)

---

## Demo screenshots

### 1511 · Pascal CLI (`10/10 PASS`)

![Pascal CLI 10/10 PASS](demos/screenshots/1511_pascal_cli.jpg)

### 1512 · WebUI desktop (LingoFuse HTTP Bridge -> ipc:tts)

![WebUI desktop](demos/screenshots/1512_webui_desktop.jpg)

### 1512 · WebUI narrow / mobile layout

![WebUI mobile](demos/screenshots/1512_webui_mobile.jpg)

### 1513 · Text-file batch report (`report.html`)

![File batch report](demos/screenshots/1513_file_batch.jpg)

---

## 授权与法律风险自评清单

> 本清单为工程自评，不构成法律意见，也不构成权利无瑕疵担保；使用或分发前请阅读根 `LICENSE`、`THIRD_PARTY_NOTICES.md` 与 `LICENSES/`。

- **根许可**：Apache-2.0（见根目录 `LICENSE`）；第三方组件保留其原许可。
- **源码再分发**：保留根 `LICENSE`、版权声明、源文件头归属与第三方许可提示；修改第三方文件须保留原声明并注明修改。
- **二进制与模型分发**：随包附带本仓库的许可与第三方声明；若 Release 附件包含第三方库/模型，按上游要求附带其许可全文与归属。
- **商业/闭源分发**：核对根许可与全部第三方许可的署名、源代码提供、专利及再分发义务。
- **专利与标准**：如涉及编解码、算法、模型或行业标准，仓库许可不授予专利许可，商业分发前自行做 FTO/专利评估。
- **无担保**：软件按“现状”提供，不附带适销性、特定用途适用性或不侵权担保，使用风险自担。
- **结论**：如不能接受上述任一残余风险，请先替换相关组件、取得授权或停止使用/分发。

## About the author

**Lao Zhang (QQ: 600585)** — independent developer (PassByYou888), maintaining the Z-family open-source projects. Projects and feedback: <https://github.com/PassByYou888>.

<!-- ZMODELS:START -->
## 可用大模型（ModelScope PassByYou888）

本项目的本地大模型由 [PassByYou888](https://www.modelscope.cn/organization/PassByYou888) 托管在 ModelScope，共 3 个适用模型；每个模型在本项目中的作用、原始发源地（上游）、许可与下载命令见 [MODELS.md](MODELS.md)，网站存档见 [zpascal.net/models.html](https://zpascal.net/models.html)。

适用模型：`moss-tts-nano-100m`、`vibevoice-1.5b`、`moss-ttsd-v0.5`
<!-- ZMODELS:END -->
