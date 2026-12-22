# Dependencies and CPU / GPU Runtime Guide

This page answers three practical questions: which Python packages are required, whether the project runs on CPU and GPU, and how to install everything.

## 1. Three separate Python environments

`zTTS-MeloTTS` uses three process layers. Keep their dependencies separate so they do not conflict.

1. **Control process and tools** (`tts_lf_service.py`, `download_models.py`, `src/ttslf/`)
   - Uses only the Python standard library and the vendored `vendor/lingofuse/` Python binding.
   - Requires Python 3.10 or newer; tested on Windows x64 with Python 3.14.7.
   - Calls the native DLLs in `deploy/` (`LingoFuse64.dll`, `z_ipc_64.dll`, `mimalloc64.dll`, `mimalloc-redirect.dll`). DLLs are not distributed in Git; obtain them with `scripts/fetch_runtime.ps1`.
2. **MeloTTS worker inference environment** (`src/ttslf/workers/melotts.py`)
   - Requires Python 3.11; tested on Windows x64 with Python 3.11.18 + `torch 2.6.0`.
   - The interpreter path is defined by `engines.melotts.python` in `config/service.json`, defaulting to `${TTS_LAB_ROOT}/envs/torchbase/Scripts/python.exe`.
   - Needs PyTorch + PyTorch Audio and the 97 pinned packages in `requirements/engine-melotts-py311.txt`.
3. **LingoFuse HTTP Bridge and optional demos** (`vendor/lingofuse/bridge.py`, WebUI proxy, file-batch demo)
   - The HTTP Bridge needs `flask` and `requests` in the control-process Python (tested with Flask 3.1.3 and requests 2.34.2).
   - `serve_web_demo.py` and `text_file_demo.py` use only the Python standard library.
   - Install command: `python -m pip install flask requests`.
   - The Pascal demo does not need Flask or requests; it only uses the control-process Python to start the service.

## 2. What the worker dependencies do

The complete pinned list is in `requirements/engine-melotts-py311.txt`.

- **PyTorch runtime:** `torch==2.6.0` and `torchaudio==2.6.0` are intentionally not in the pinned file; install the CPU or CUDA wheel first.
- **Text and multilingual frontend:** `transformers==4.27.4`, `tokenizers==0.13.3`, `cn2an==0.5.24`, `pypinyin==0.56.0`, `jieba==0.42.1`, `g2p-en==2.1.0`, `eng_to_ipa==0.0.2`, `g2pkk==0.1.2`, `fugashi==1.3.0`, `unidic-lite==1.0.8`, `mecab-python3==1.0.9`, `jaconv==0.5.0`, `pykakasi==2.2.1`, `langid==1.1.6`, `num2words==0.5.14`, `anyascii==0.3.3`, `Unidecode==1.4.0`, and related packages for text normalization and phoneme conversion.
- **Audio I/O and resampling:** `soundfile==0.14.0`, `librosa==0.9.1`, `pydub==0.25.1`, `audioread==3.1.0`, `resampy==0.4.3`, `numba==0.68.1`, `llvmlite==0.50.0`, `scipy==1.17.1`, `numpy==2.4.6`, used for WAV output, STFT, and resampling.
- **Model and cache helpers:** `huggingface_hub==0.36.2`, `cached_path==1.8.10`, `filelock==3.32.7`, `fsspec==2026.9.0`, `PyYAML==6.0.5`, `requests==2.34.2`, `tqdm==4.70.2`, and related packages.
- **Vendored MeloTTS interface:** `engines/MeloTTS` is included in the repository (MIT); **`pip install melo` and cloning from the network are not required**. Only `melo/text/__init__.py` was adjusted to import BERT modules lazily.
- **Local BERT loading:** `transformers` loads `bert-base-multilingual-uncased` from the local directory and never contacts HuggingFace at runtime.

## 3. Can it run on CPU? Yes, verified

Yes. The default configuration uses CPU (`device` is `cpu` in `config/service.json`). Verified on a Windows x64 CUDA-capable machine:

- Worker environment: Python 3.11.18 + `torch 2.6.0` (a CPU wheel also works; the test machine used `2.6.0+cu124`, which runs in CPU mode too).
- Self-test command: `python -X utf8 tts_lf_service.py --selftest --engine melotts --text "..."`.
- Result: `ok=true`, 44.1 kHz mono WAV output; long sentences typically run at RTF about 0.7-1.9 depending on text length and system load; Pascal demo passes 10/10.
- Machines without a GPU work fully; the first model load takes about ten seconds or more, and synthesis speed depends on the CPU.

## 4. Can it run on GPU? Yes, verified

Yes. The worker passes `device` from `config/service.json` to `melo.api.TTS(..., device=...)`; set it to `cuda` or `cuda:0` to use an NVIDIA GPU. Verified on a Windows x64 CUDA environment with `torch 2.6.0+cu124`:

- `torch.cuda.is_available()` is `True`.
- With `device=cuda`, the self-test returns `ok=true`, `sample_rate=44100`, with GPU metrics slightly better than CPU on the same sentence.
- The CUDA GPU used for verification was an older inference card, so short-sentence speedup over CPU was modest; **CPU remains the default** for best compatibility and lowest memory use. Switch to `cuda` for newer GPUs or long batches.
- At least 4 GB of GPU memory is recommended (model weights are about 200 MB plus the offline BERT files are about 1.3 GB; actual memory depends on batch size and text length).

Steps to switch to GPU:

1. Confirm that an NVIDIA driver and CUDA 12.4-capable runtime are available.
2. Install the CUDA version of PyTorch in the worker environment:

```powershell
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cu124
```

3. Change `engines.melotts.device` in `config/service.json` from `cpu` to `cuda` (or `cuda:0`).
4. Run `python -X utf8 tts_lf_service.py --selftest --engine melotts --text "Hello from GPU."` and verify `ok=true`.
5. To switch back to CPU, change `device` back to `cpu`. No dependency reinstall is needed; the CUDA build of torch also runs on CPU.

## 5. Fresh installation on a new machine (CPU recommended)

Prerequisites: Windows x64, Python 3.11 for the worker, Python 3.10+ for the control process, and Git or a downloaded repository archive.

```powershell
cd <repository>
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
python scripts\download_models.py --hash

# Optional dependencies for the HTTP Bridge in the control-process Python
python -m pip install flask requests

# Worker virtual environment (Python 3.11)
<Python>\python.exe -m venv "%TTS_LAB_ROOT%\envs\torchbase"
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install --upgrade pip
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt

# Verify dependencies and service
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -c "import torch, torchaudio, transformers, librosa, soundfile; print(torch.__version__, transformers.__version__)"
python -X utf8 tts_lf_service.py --engines
python -X utf8 tts_lf_service.py --selftest --engine melotts
```

If `<Python>` does not exist, replace it with the local Python 3.11 `python.exe`. The `python` field in `config/service.json` defaults to `${TTS_LAB_ROOT}\envs\torchbase\Scripts\python.exe`, so no path edit is needed.

## 6. Troubleshooting

- **`ModuleNotFoundError: No module named 'torch'` or `transformers`:** the worker Python selected in `config/service.json` does not have the dependencies installed. Check the `python` path and run `pip install` with that interpreter.
- **`ModuleNotFoundError: No module named 'flask'`:** this is a dependency of the HTTP Bridge; install it into the control-process Python that runs `bridge.py`: `python -m pip install flask requests`.
- **Missing `deploy\LingoFuse64.dll`:** run `powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source <lingofuse-root>\Binary`, or copy the 4 DLLs into `deploy\`.
- **Missing model or checksum failure:** run `python scripts\download_models.py --check --hash` to locate missing or abnormal files, then `--hash` to download them again; see `docs/MODELS.md`.
- **`torch.cuda.is_available()` is False:** make sure the `cu124` wheel is installed, the driver is working, and `device` is set to `cuda`; CPU mode is unaffected.
- **Port already in use:** the WebUI default port is 8091 and the HTTP Bridge default is 8081. Change them with `-WebPort`, `-BridgePort`, or `serve_web_demo.py --port`.