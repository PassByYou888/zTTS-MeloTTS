# zTTS-MeloTTS

**Standalone single-backend text-to-speech (TTS) project: MeloTTS Chinese model (myshell-ai, PyTorch, MIT) + LingoFuse service + Pascal client and CLI demo.**

The zTTS series splits every TTS backend into an independently downloadable, runnable and publishable open-source project. This is project 2 of the series: `zTTS-MeloTTS`, containing only the MeloTTS Chinese backend. By default it downloads its model and offline BERT files from the independent ModelScope repository `PassByYou888/tts-lf-melotts`.

## Features

- Single-engine Python service: `tts_lf_service.py` exposes App `TTS` (endpoint `ipc:tts`) over LingoFuse and registers only the `melotts` engine.
- MeloTTS Chinese (PyTorch): female voice `ZH`, 44.1 kHz, CPU inference by default (on Tesla P40 GPU it was slower in earlier tests); offline BERT is mapped to local folders with no HuggingFace network access.
- Vendored upstream source: `engines/MeloTTS/` (myshell-ai/MeloTTS, MIT, 90 files) ships in Git, so no clone is needed; `melo/text/__init__.py` has a small Windows-friendly lazy BERT import patch for the enabled language.
- Standalone model downloader: `download_models.py` (Python standard library only) reads `config/models.json` and downloads 2 model groups with 8 files (MeloTTS Chinese 198.1 MB + `bert-base-multilingual-uncased` 1.3 GB) from `PassByYou888/tts-lf-melotts`, with size verification, SHA256 verification and `.part` resume support.
- Pascal client and CLI demo: `clients/pascal/` contains the Pascal units; `demos/pascal/_1511_ZTTS_MeloTTS_CLI/ztTTS_MeloTTS_demo_cli.lpr` is copied from `TTSPascal_Demo` and adapted into a 10-check single-backend self-test.
- Verified on Windows x64: compiled with FPC 3.2.2; `_1511_ZTTS_MeloTTS_CLI.exe --auto` returned 10/10 PASS on AIBASE5; `download_models.py --check --hash` verified 2/2 models complete (8/8 files).

## Quick start (Windows x64)

```powershell
cd <repo>
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
python scripts\download_models.py --hash
python scripts\download_models.py --check --hash
python -m venv "$env:TTS_LAB_ROOT\envs\torchbase"
& "$env:TTS_LAB_ROOT\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "$env:TTS_LAB_ROOT\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt
python -X utf8 tts_lf_service.py --selftest --engine melotts --text "Hello from zTTS-MeloTTS."
powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source X:\LingoFuse\Binary
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
$env:TTS_LF_PYTHON = 'C:\Python314\python.exe'
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --auto
```

- Control process: any Python 3.10+ (tested with 3.14.7), standard library only plus the vendored `vendor/lingofuse`.
- Worker: Python 3.11 virtual environment with torch 2.6.0 CPU + `requirements/engine-melotts-py311.txt`; vendored `engines/MeloTTS` is added to `sys.path`.
- Build chain: Lazarus 4.8 / FPC 3.2.2, Z core Pascal units, LingoFuse Pascal bindings; four LingoFuse native DLLs are fetched by script and ignored by Git.
- Expected demo result: `RESULT: 10/10 PASS`, with result JSON/log written next to the exe. Evidence lives under `source-data/`.

## Model and upstream

- Model: MeloTTS Chinese (myshell-ai/MeloTTS-Chinese, MIT) plus `bert-base-multilingual-uncased` (Apache-2.0). Upstream: https://github.com/myshell-ai/MeloTTS
- ModelScope mirror used by default: https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts
- Model weights and LingoFuse native DLLs are not distributed in Git.

## Scope and license

- Verified only on Windows x64; Linux, macOS and ARM are untested.
- Single backend only (MeloTTS Chinese via PyTorch CPU); CLI demo only, no GUI.
- Project code and docs are Apache-2.0 (see `LICENSE`); third-party notices are in `THIRD_PARTY_NOTICES.md` and `LICENSES/`.
