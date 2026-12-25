# Build and Run (zTTS-MeloTTS)

> **Z core units are bundled**: the complete Z core Pascal source copy ships in `demos\pascal\zcore`; `-ZCoreDir` / `Z_CORE_DIR` defaults to that folder, so no external Z core path is required.


This page covers preparing a new machine, downloading models, installing the CPU or GPU worker, starting the service and HTTP Bridge, running the three demos, and building and verifying the Pascal demo. See `docs/DEPENDENCIES.md` for dependency details and troubleshooting, `docs/MODELS.md` for model details, and `docs/DEMOS.md` for demo details.

## Verified environment (L1 runtime)

- Operating system: Windows x64 (Windows 11, CPU and CUDA environments).
- Service control process: Python 3.14.7 (standard library + repository `vendor/lingofuse`); the HTTP Bridge additionally uses Flask 3.1.3 and requests 2.34.2.
- MeloTTS worker: Python 3.11.18 virtual environment, PyTorch 2.6.0 (both CPU and cu124 builds verified), `requirements/engine-melotts-py311.txt`; MeloTTS source is vendored in `engines/MeloTTS/`.
- Pascal client and demo: Lazarus 4.8 / FPC 3.2.2 `x86_64-win64/fpc.exe`.
- WebUI / file-batch demos: Python standard-library HTTP server + headless browser screenshot verification.
- Not verified: Linux, macOS, ARM, and Delphi compilation/runtime (this repository does not claim Delphi support); only the MeloTTS Chinese backend is included.

## First-time setup

1. Choose a data root: set `TTS_LAB_ROOT`; if unset, `<repository>\data` is used. Models go in `%TTS_LAB_ROOT%\models\melotts-zh` and `%TTS_LAB_ROOT%\models\bert-base-multilingual-uncased`, the worker virtual environment in `%TTS_LAB_ROOT%\envs\torchbase`, and output in `%TTS_LAB_ROOT%\out`.
2. Download and verify models:

```powershell
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
python scripts\download_models.py --hash
python scripts\download_models.py --check --hash
```

3. Create the worker environment (CPU default; see the next section for GPU):

```powershell
<Python>\python.exe -m venv "%TTS_LAB_ROOT%\envs\torchbase"
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt
```

4. Prepare the LingoFuse native DLLs: run `scripts\fetch_runtime.ps1 -Source <directory containing the 4 DLLs>`. The script copies `LingoFuse64.dll`, `z_ipc_64.dll`, `mimalloc64.dll`, and `mimalloc-redirect.dll` into `deploy\`. The compiled demo also needs these 4 DLLs beside the executable in `demos\pascal\Binary\`.
5. Optional HTTP Bridge / WebUI dependencies: run `python -m pip install flask requests` with the control-process Python.

## GPU (CUDA) configuration

1. Replace the worker PyTorch with the cu124 build:

```powershell
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cu124
```

2. Edit `config/service.json` and change `engines.melotts.device` from `cpu` to `cuda` (or `cuda:0`).
3. Verify:

```powershell
python -X utf8 tts_lf_service.py --selftest --engine melotts --text "Hello from GPU."
```

The returned JSON should contain `"ok": true`. To return to CPU, change `device` back to `cpu`; no dependency reinstall is needed. Exact CUDA and CPU metrics from the latest run are stored in `source-data/demo/`.

## Service self-test and startup

```powershell
python -X utf8 tts_lf_service.py --engines
python -X utf8 tts_lf_service.py --selftest --engine melotts --text "Hello from zTTS-MeloTTS."

# Foreground resident service: registers LingoFuse App TTS, endpoint ipc:tts
python -X utf8 tts_lf_service.py --endpoint ipc:tts
# Or use the script
powershell -ExecutionPolicy Bypass -File scripts\start_service.ps1 -Foreground
```

- `--engines` should show exactly one engine, `melotts`, with `python_ok=true` and `model_ok=true`.
- `--selftest` returns JSON containing `"ok": true` and `audio_path`; the first synthesis includes model loading and takes roughly 25 seconds or more.
- The resident service registers LingoFuse App `TTS` and endpoint `ipc:tts` until it receives `tts.shutdown` or the process exits.

## Start the LingoFuse HTTP Bridge (for WebUI and file-batch demos)

```powershell
# Requires tts_lf_service.py running; Flask/requests must be installed in the control-process Python
python -X utf8 vendor\lingofuse\bridge.py --endpoint ipc:tts --app TTS --port 8081 --timeout 300000 --no-precheck
```

- The bridge listens on `http://0.0.0.0:8081/` with route `/<app>/<api>`, i.e. `POST http://127.0.0.1:8081/TTS/tts.synthesize`.
- The request body is the synthesis parameter JSON directly, for example `{"text":"Hello, world.","engine":"melotts","voice":"ZH","speed":1.0}`.
- `--timeout 300000` sets a 300-second call timeout so that the first model load is not cut off by a default short timeout.
- Verify with `Invoke-WebRequest http://127.0.0.1:8081/TTS/tts.ping -Method Post -ContentType 'application/json' -Body '{}'`; it should return `"ok":true`.

## Start the WebUI / mobile web demo (1512)

Start the service, Bridge, and web server in one command:

```powershell
$env:TTS_LAB_ROOT = '<data-root>'
$env:TTS_LF_PYTHON = '<Python>\python.exe'
powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1
```

- On the local PC: `http://127.0.0.1:8091/`; on a phone connected to the same local network: `http://<PC-LAN-IP>:8091/` (the script prints the address).
- Stop: append `-Stop` to the command.
- To start the three processes manually in separate terminals, see `demos/web/_1512_ZTTS_MeloTTS_WebUI/README.md`.
- The web server `serve_web_demo.py` listens on `0.0.0.0:8091` by default; `/api/synthesize` proxies to the Bridge, and `/audio/<wav>` serves WAV files with Range support.

## Run the text-file batch demo (1513)

With the service and Bridge running:

```powershell
python -X utf8 demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\text_file_demo.py `
  --file demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\sample_en.txt `
  --out-dir <data-root>\out\file_demo_1513 --title "zTTS-MeloTTS File Batch Demo"
```

Output: `01_sample_en.wav`, `02_sample_en.wav`, `03_sample_en.wav`, `manifest.json`, and `report.html`. See the demo's `README.md` for all options.

## Build the Pascal demo (FPC 3.2.2)

```powershell
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
```

> Pascal Make: the .lpi project is generated/corrected by `demos\pascal\pmmake.pms`; build with `pmmake demos\pascal\pmmake.pms --build --mode=Release` (Z core units must be on the global FPC path).

Or run the compiler manually:

```powershell
& '<Lazarus>\fpc\3.2.2\bin\x86_64-win64\fpc.exe' -Mdelphi `
  -Fu"<repository>\clients\pascal" `
  -Fu'<core-lib>' `
  -Fu'<lingofuse-root>\pascal' `
  -FU"<repository>\Temp\dcu" `
  -o"<repository>\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe" `
  "<repository>\demos\pascal\_1511_ZTTS_MeloTTS_CLI\ztTTS_MeloTTS_demo_cli.lpr"
```

- If the Z core Pascal units are not in `<core-lib>`, use the actual mounted paths such as `<workspace>\rootlink` and `<workspace>\rootlink\LingoFuse\pascal`.
- The output `Binary\` directory beside the executable must contain the 4 LingoFuse native DLLs.

## Run the Pascal demo (1511)

```powershell
$env:TTS_LF_PYTHON = '<Python>\python.exe'
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --auto
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --synth --engine=melotts --text="Hello, world."
```

- `--auto` starts the service, runs 10 checks, and stops the service; it exits with code 0 on 10/10 PASS.
- Results are written beside the executable as `_1511_ZTTS_MeloTTS_CLI_result.json` and `_1511_ZTTS_MeloTTS_CLI_run.log`; the default WAV is in the service `out_dir\pascal_melotts_demo.wav`.
- The demo locates `tts_lf_service.py` by walking up parent directories or using `TTS_LF_ROOT`. `TTS_LF_PYTHON` selects the control-process Python; when unset, common candidate paths are tried.

## Latest recorded test outputs

See `source-data/demo/` for the current evidence files:

- `_1511_ZTTS_MeloTTS_CLI_result.json` and `_1511_ZTTS_MeloTTS_CLI_run.log`: Pascal demo result and log.
- `selftest_cpu_20261222.json`: CPU service self-test.
- `selftest_gpu_20261222.json`: CUDA service self-test.
- `download_test.log`: model verification log (2/2 models, 8/8 files passed SHA256).