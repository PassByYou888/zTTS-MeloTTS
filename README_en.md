# zTTS-MeloTTS

**Standalone single-backend text-to-speech (TTS) project: MeloTTS Chinese (myshell-ai, PyTorch, MIT) + LingoFuse service + Pascal CLI demo + responsive WebUI/mobile demo + text-file batch demo.**

zTTS splits every TTS backend into its own downloadable, runnable, independently published open-source repository. This is project 2 of the series: `zTTS-MeloTTS`, containing only the MeloTTS Chinese backend. Model weights are downloaded from the dedicated ModelScope repository `PassByYou888/tts-lf-melotts`; the repository does not ship weights.

## Highlights

- Single-engine Python service: `tts_lf_service.py` exposes LingoFuse App `TTS` (endpoint `ipc:tts`) with only the `melotts` engine; model loading and synthesis live in `src/ttslf/workers/melotts.py`.
- MeloTTS Chinese: voice `ZH`, 44.1 kHz, PyTorch; **CPU is the default**, **GPU (CUDA) is also supported and verified**.
- Vendored upstream source: `engines/MeloTTS/` (myshell-ai/MeloTTS, MIT, 90 files) ships in Git; only `melo/text/__init__.py` has a local Windows-friendly lazy-import tweak for BERT.
- Standalone model downloader: `download_models.py` (stdlib only) downloads 2 model groups / 8 files from `PassByYou888/tts-lf-melotts` (MeloTTS Chinese 198 MB + `bert-base-multilingual-uncased` 1.3 GB) with size checks, SHA256 checks and `.part` resume.
- **Pascal CLI demo (1511)**: `demos/pascal/_1511_ZTTS_MeloTTS_CLI/`, copied from `TTSPascal_Demo` and adapted to the single backend; 10 checks, `RESULT: 10/10 PASS`.
- **WebUI / mobile demo (1512)**: `demos/web/_1512_ZTTS_MeloTTS_WebUI/`, responsive page; browser/phone posts to LingoFuse HTTP Bridge `POST /TTS/tts.synthesize`, plays and downloads WAV.
- **Text-file batch demo (1513)**: `demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/`, reads a `.txt` file, synthesizes each paragraph, writes numbered WAVs, `manifest.json` and a styled `report.html` with audio players.

## CPU and GPU

- **CPU: works and is the default.** Set `device` in `config/service.json` to `cpu` (the shipped default) and install the CPU PyTorch wheel. GPU 环境（CUDA） (Windows x64) self-test: `ok=true`, RTF roughly 0.7–2.5 depending on text length and warm-up.
- **GPU: works and is verified.** The worker passes `device` into `melo.api.TTS(..., device=...)`; set it to `cuda` or `cuda:0`. On GPU 环境（CUDA） (GPU 环境（CUDA）, CUDA 12.6, `torch 2.6.0+cu124`), `torch.cuda.is_available()` is `True`; the same 28-character self-test gave synth 7.148 s / RTF 2.003 on GPU vs synth 8.527 s / RTF 2.414 on CPU. The older NVIDIA GPU gives only a modest short-sentence speedup, so CPU stays the default; newer GPUs or long batches can switch to `cuda`.
- Details, dependency categories and troubleshooting: [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md).

## Python dependencies

1. **Control process / tools** (`tts_lf_service.py`, `download_models.py`, `src/ttslf/`): Python 3.10+ (tested 3.14.7), stdlib + vendored `vendor/lingofuse`; no third-party packages.
2. **MeloTTS worker** (`src/ttslf/workers/melotts.py`): Python 3.11 (tested 3.11.18). Install `torch==2.6.0` and `torchaudio==2.6.0`, then `requirements/engine-melotts-py311.txt` (97 pinned packages):
   - text/multilingual frontend: `transformers==4.27.4`, `tokenizers==0.13.3`, `cn2an==0.5.24`, `pypinyin==0.56.0`, `jieba==0.42.1`, `g2p-en==2.1.0`, `eng_to_ipa==0.0.2`, `fugashi==1.3.0`, `unidic-lite==1.0.8`, `mecab-python3==1.0.9`, `langid==1.1.6`, `num2words==0.5.14`, etc.;
   - audio I/O and DSP: `soundfile==0.14.0`, `librosa==0.9.1`, `pydub==0.25.1`, `resampy==0.4.3`, `scipy==1.17.1`, `numpy==2.4.6`, `numba==0.68.1`, etc.;
   - model/cache helpers: `huggingface_hub==0.36.2`, `cached_path==1.8.10`, `requests==2.34.2`, etc.
   - `engines/MeloTTS` is vendored; **`pip install melo` is NOT needed**; BERT is loaded from a local directory, never HuggingFace.
3. **LingoFuse HTTP Bridge + optional demos**: install `flask` and `requests` into the control-process Python (tested Flask 3.1.3, requests 2.34.2). `serve_web_demo.py` and `text_file_demo.py` themselves use only the standard library. Pascal demo needs neither Flask nor requests.

```powershell
# CPU worker (default, recommended first)
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt

# CUDA 12.4 worker (then set "device": "cuda" in config\service.json)
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cu124
```

## Models: where to download

- ModelScope repository: https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts
- 2 model groups, 8 files, ~1.55 GB:
  - `melotts-zh`: `checkpoint.pth` (207,770,124 B) + `config.json` (2,296 B) -> `%TTS_LAB_ROOT%\models\melotts-zh\`
  - `bert-base-multilingual-uncased`: `config.json`, `model.safetensors`, `pytorch_model.bin`, `tokenizer.json`, `tokenizer_config.json`, `vocab.txt` -> `%TTS_LAB_ROOT%\models\bert-base-multilingual-uncased\`

```powershell
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
python scripts\download_models.py --hash
python scripts\download_models.py --check --hash
```

Expected: `模型完整 2 / 2，缺失文件 0，异常文件 0`. See [`docs/MODELS.md`](docs/MODELS.md) for sizes, SHA256 values and offline BERT mapping.

## Quick start (Windows x64)

```powershell
cd <repo>
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')

# 1) models
python scripts\download_models.py --hash
python scripts\download_models.py --check --hash

# 2) worker venv (Python 3.11)
<Python>\python.exe -m venv "%TTS_LAB_ROOT%\envs\torchbase"
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt

# 3) service self-test
python -X utf8 tts_lf_service.py --engines
python -X utf8 tts_lf_service.py --selftest --engine melotts --text "你好，这里是 zTTS-MeloTTS 单后端语音服务的合成自检。"

# 4) HTTP bridge dependency (optional, for WebUI / file batch demos)
python -m pip install flask requests

# 5) one-command WebUI / service / HTTP bridge
$env:TTS_LF_PYTHON = '<Python>\python.exe'
powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1
# PC: http://127.0.0.1:8091/   Phone (same Wi-Fi): http://<PC-LAN-IP>:8091/
# Stop: append -Stop to start_web_demo.ps1

# 6) file batch demo (while service and bridge are running)
python -X utf8 demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\text_file_demo.py `
  --file demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\sample_zh.txt `
  --out-dir <tts-workspace>\out\file_demo_1513 --title "zTTS-MeloTTS 文件合成演示"

# 7) Pascal demo
powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source <lingofuse-root>\Binary
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --auto
```

The service registers LingoFuse App `TTS` at `ipc:tts`. The HTTP Bridge listens on port 8081 (`--timeout 300000`), runs `POST /TTS/tts.synthesize`, and converts HTTP JSON to LingoFuse Call. The Web server defaults to port 8091 (8090 may be used by other local ASR services). See [`docs/BUILD_AND_RUN.md`](docs/BUILD_AND_RUN.md) and [`docs/API.md`](docs/API.md).

## Architecture

```mermaid
flowchart LR
  P["Pascal CLI 1511"] -->|"LingoFuse ipc:tts (App TTS)"| S["tts_lf_service.py"]
  W["WebUI 1512 (desktop / phone)"] --> H["serve_web_demo.py :8091"]
  F["File Batch 1513"] -->|"POST /TTS/tts.synthesize"| B["LingoFuse HTTP Bridge :8081"]
  H -->|"POST /TTS/tts.synthesize"| B
  B --> S
  S --> C["worker melotts.py (torchbase, CPU default / CUDA optional)"]
  C --> D["engines/MeloTTS (vendored)"]
  C --> E["models/melotts-zh + bert-base-multilingual-uncased"]
  C --> O["44.1 kHz WAV"]
```

## Verified results (2026-12-22, GPU 环境（CUDA）, Windows x64 + GPU 环境（CUDA）)

- Pascal CLI `10/10 PASS`, exit 0; 6.84 s WAV @ 44.1 kHz, synth 11.88 s, RTF 1.74.
- Service self-test CPU: 28 chars, duration 3.533 s, synth 8.527 s, RTF 2.414, `ok=true`.
- Service self-test CUDA (`device=cuda`): duration 3.568 s, synth 7.148 s, RTF 2.003, `ok=true`.
- WebUI: `/api/health` `ok=true`; real desktop and narrow-screen syntheses 7.33–7.48 s WAV, RTF 0.73–0.93; 60-char request 7.832 s, RTF 1.574.
- File batch: 3/3 paragraphs, total duration 25.88 s, average RTF 0.80, 3 WAVs + `manifest.json` + `report.html`.
- Model check: 2/2 groups, 8/8 files SHA256 pass; ModelScope URLs reachable (HTTP 200/206 on Range requests).
- Evidence: `source-data/demo/` and `source-data/download_test.log`.

## Docs and licenses

- [`docs/DEPENDENCIES.md`](docs/DEPENDENCIES.md) (Chinese): dependencies, CPU/GPU install, troubleshooting.
- [`docs/MODELS.md`](docs/MODELS.md) (Chinese): model repo, files, SHA256, download.
- [`docs/DEMOS.md`](docs/DEMOS.md) (Chinese): all three demos with commands and results.
- [`docs/BUILD_AND_RUN.md`](docs/BUILD_AND_RUN.md) (Chinese): build, startup, Pascal compilation.
- [`docs/API.md`](docs/API.md) (Chinese): LingoFuse API and HTTP Bridge routes.
- Repo code/docs: Apache-2.0 (`LICENSE`); third-party notices in `THIRD_PARTY_NOTICES.md` and `LICENSES/`.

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

## Technology Systems

Classified by source files:

- Audio Codec & Speech (S16)
- Cross-Language RPC & Distributed Systems (S07)
- AI (S17)

## Code Statistics

- Code lines (non-empty, non-comment): 33,103
- Physical lines: 42,118
- Code files: 130
- Language breakdown: Python 27,281 (82.4%); Pascal 5,182 (15.7%); HTML/CSS 383 (1.2%); Shell/Bat/PS 257 (0.8%)
- Counting rules: code lines are non-empty, non-comment lines; binaries and form/project descriptor files are excluded.
