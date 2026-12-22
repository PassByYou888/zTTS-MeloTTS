# Demos

zTTS-MeloTTS provides three demos, all synthesizing 44.1 kHz speech through the LingoFuse `TTS` app (endpoint `ipc:tts`).

- `pascal/_1511_ZTTS_MeloTTS_CLI/`: Pascal command-line client demo with 10 checks (`--auto`), verifying both the service and the Pascal client. See `pascal/README.md`.
- `web/_1512_ZTTS_MeloTTS_WebUI/`: responsive web / mobile demo. Open the same page in a desktop or mobile browser, enter text, synthesize through the LingoFuse HTTP Bridge (`POST /TTS/tts.synthesize`), play the result, and download the WAV. See `web/_1512_ZTTS_MeloTTS_WebUI/README.md`.
- `file_batch/_1513_ZTTS_MeloTTS_FileReader/`: text-file batch demo. Reads a `.txt` file paragraph by paragraph, synthesizes each segment, and writes numbered WAVs, `manifest.json`, and a self-contained `report.html` with audio players. See `file_batch/_1513_ZTTS_MeloTTS_FileReader/README.md`.
- `screenshots/`: real-run screenshots (JPG), embedded at the end of the root `README.md`.

## Start the WebUI in one command (service + HTTP Bridge)

```powershell
$env:TTS_LAB_ROOT = '<data-root>'
$env:TTS_LF_PYTHON = '<Python>\python.exe'
powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1
```

The script ensures that `tts_lf_service.py` (App `TTS`, `ipc:tts`), `vendor/lingofuse/bridge.py` (HTTP Bridge, default 8081, 300-second timeout), and `serve_web_demo.py` (web server, default 8091) are running. It prints local and LAN addresses; a phone on the same Wi-Fi can open the LAN URL. Append `-Stop` to stop all three processes.

For dependency, CPU/GPU, model download, and startup details, see `docs/DEPENDENCIES.md`, `docs/MODELS.md`, and `docs/BUILD_AND_RUN.md`. For complete demo details, see `docs/DEMOS.md`.