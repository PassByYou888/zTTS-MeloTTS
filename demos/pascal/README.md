# _1511_ZTTS_MeloTTS_CLI — Pascal Command-Line Demo for zTTS-MeloTTS

This demo was copied from `_1500_TTS_CLI` (`tts_demo_cli.lpr`) in `TTSPascal_Demo` and adapted for the single-backend zTTS-MeloTTS project:

- Program and output file names were changed to `_1511_ZTTS_MeloTTS_CLI`.
- `info` and `list_engines` assertions changed from `>= 8` to `>= 1`; `list_voices_melotts`, `synth_melotts`, and `workers_ready` check only the `melotts` backend.
- The default engine is `melotts`, the output WAV is `pascal_melotts_demo.wav`, and the default text is a zTTS-MeloTTS single-backend service test sentence in English.

## Usage

```powershell
$env:TTS_LAB_ROOT = '<data-root>'      # data root that already has models and the venv
$env:TTS_LF_PYTHON = '<Python>\python.exe'
.\_1511_ZTTS_MeloTTS_CLI.exe --auto
.\_1511_ZTTS_MeloTTS_CLI.exe --synth --engine=melotts --text="Hello, world."
```

- `--auto` runs 10 checks: `service_ready`, `client_connect`, `info`, `list_engines`, `list_voices_melotts`, `synth_melotts`, `error_unknown_engine`, `error_empty_text`, `workers_ready`, and `service_stopped`.
- Results are written to `_1511_ZTTS_MeloTTS_CLI_result.json` and `_1511_ZTTS_MeloTTS_CLI_run.log`; the WAV is written to the service `out_dir`.
- Verified on Windows x64 with FPC 3.2.2: `RESULT: 10/10 PASS`, exit 0; evidence is in `source-data/demo/`.
- The README screenshot `demos/screenshots/1511_pascal_cli.jpg` is a terminal-style rendering of this real run output (content from `_1511_ZTTS_MeloTTS_CLI_run.log`).

## Build

See `scripts/build_pascal_demo.ps1` and `docs/BUILD_AND_RUN.md`. Requires FPC 3.2.2, the Z core Pascal units, and the LingoFuse Pascal bindings. The 4 LingoFuse native DLLs must be beside the executable (`scripts/fetch_runtime.ps1` can copy them).

```powershell
powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source <lingofuse-root>\Binary
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
```