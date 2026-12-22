# zTTS-MeloTTS Platform and Compiler Compatibility

## Summary

- Project: MeloTTS Chinese (myshell-ai, PyTorch, MIT) single-backend TTS service + LingoFuse (App `TTS`, endpoint `ipc:tts`) + Pascal client demo + responsive WebUI (LingoFuse HTTP Bridge) + text-file batch synthesis demo + standalone model downloader.
- Languages and stacks: Python 3 (service `tts_lf_service.py` and `src/ttslf/`, standard library + `vendor/lingofuse`; control process tested with Python 3.14.7, worker with Python 3.11 + PyTorch 2.6), Object Pascal (`clients/pascal/` + FPC 3.2.2 demo), Python standard-library HTTP server/downloader/file-batch demo, and PowerShell scripts.
- Compatibility levels: L1 runtime verification; L2 compile-time verification; L3 source available but not verified; L4 not supported.

## Verified environments (L1)

- **Windows x64 - service:** Python 3.14.7 runs `tts_lf_service.py --engines` and `--selftest --engine melotts`, returning `ok: true`; `--engines` lists only the `melotts` engine with `python_ok=true` and `model_ok=true`.
- **Windows x64 - MeloTTS worker (CPU):** Python 3.11 + PyTorch 2.6.0 + `requirements/engine-melotts-py311.txt`; models `melotts-zh` + `bert-base-multilingual-uncased`; 44.1 kHz; self-test passes with `ok: true`; Pascal demo passes 10/10.
- **Windows x64 - MeloTTS worker (GPU):** `torch 2.6.0+cu124` with a CUDA 12.6-capable driver environment; `torch.cuda.is_available()=True`; `device=cuda` self-test returns `ok: true`. The CUDA GPU available during testing was an older card, so short-sentence speedup was modest and CPU remains the default.
- **Windows x64 - Pascal demo (FPC 3.2.2):** compiled with exit code 0; `_1511_ZTTS_MeloTTS_CLI.exe --auto` reports 10/10 PASS, exit 0. It covers starting/attaching to the service, connection, `tts.info`, `tts.list_engines`, `tts.list_voices`, MeloTTS synthesis (RIFF/WAVE validation), unknown-engine error code, empty-text error code, worker ready, and stopping the service. Evidence is under `source-data/demo/`.
- **Windows x64 - LingoFuse HTTP Bridge:** `vendor/lingofuse/bridge.py` (Flask 3.1.3, requests 2.34.2) listens on port 8081; `POST /TTS/tts.ping` and `POST /TTS/tts.synthesize` were tested successfully; `--timeout 300000` avoids timeouts during the first model load.
- **Windows x64 - WebUI 1512:** `serve_web_demo.py` (standard library, port 8091) serves the responsive desktop and narrow-screen pages; `/api/health` returns `ok=true`; real synthesis produces 44.1 kHz WAV audio; `/audio/<wav>` supports Range 206; desktop and mobile screenshots are stored in `demos/screenshots/`.
- **Windows x64 - File batch 1513:** `text_file_demo.py` reads the 3 paragraphs in `sample_en.txt`, synthesizes all 3/3 through the HTTP Bridge, and generates 3 WAV files, `manifest.json`, and `report.html`.
- **Model downloader:** `download_models.py` uses only the Python standard library; `--check --hash` returns 2/2 model groups complete (8/8 files: `melotts-zh` 2 files at 198.1 MB, `bert-base-multilingual-uncased` 6 files at 1.3 GB); all 8 ModelScope URLs respond to HTTP Range requests with 200/206.

## Not verified or not supported

- Linux, macOS, and ARM platforms are not compiled or run; LingoFuse native libraries and the Z core Pascal units must be provided for each platform separately.
- Delphi compilation/runtime is not verified; this repository records only FPC 3.2.2 test evidence.
- Only the MeloTTS Chinese backend and voice `ZH` are enabled; English, Japanese, French, and Spanish models are not enabled.
- There is no native desktop GUI; the repository provides a Pascal CLI demo, a responsive WebUI for desktop/mobile browsers, and a text-file batch demo.
- Automatic long-text chunking (the WebUI accepts up to 2000 characters per request) and reference-audio cloning are not implemented; the file-batch demo splits text manually by blank lines or lines.

## Build chain and runtime environment

- Control process: Python 3.10+ (tested with 3.14.7); the service core has no third-party packages. `vendor/lingofuse` binds 4 native DLLs (`LingoFuse64.dll`, `z_ipc_64.dll`, `mimalloc64.dll`, `mimalloc-redirect.dll`, copied by `scripts/fetch_runtime.ps1`, not tracked in Git). The HTTP Bridge needs Flask + requests.
- Worker: Python 3.11 virtual environment; dependencies are pinned in `requirements/engine-melotts-py311.txt` (install torch/torchaudio 2.6.0 separately from the CPU or CUDA index). `config/service.json` points `python` to `${TTS_LAB_ROOT}/envs/torchbase/Scripts/python.exe` and `repo_dir` to `${REPO_ROOT}/engines/MeloTTS`.
- Model files: `config/models.json` fixes the size and SHA256 of all 8 runtime files. The model source is `PassByYou888/tts-lf-melotts` (Chinese model prefix is empty, BERT prefix is `bert-base-multilingual-uncased`).
- Pascal demo: Lazarus 4.8 / FPC 3.2.2; `scripts/build_pascal_demo.ps1` invokes `fpc.exe -Mdelphi` and links `clients/pascal/`, Z core units, and the LingoFuse Pascal bindings.
- Screenshot policy: real-run PNG screenshots are converted to JPG at quality 50, dimensions are checked, and the source PNG is not committed; JPG screenshots are embedded at the end of the README with captions.