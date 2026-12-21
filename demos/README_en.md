# Demos

zTTS-MeloTTS ships three runnable demos, all using the LingoFuse `TTS` app (`ipc:tts`) to synthesize 44.1 kHz Chinese speech.

- `pascal/_1511_ZTTS_MeloTTS_CLI/`: Pascal CLI client with a 10-check `--auto` self-test.
- `web/_1512_ZTTS_MeloTTS_WebUI/`: responsive desktop/mobile web page. It posts to the LingoFuse HTTP Bridge (`POST /TTS/tts.synthesize`), plays the WAV, and offers a download link.
- `file_batch/_1513_ZTTS_MeloTTS_FileReader/`: text-file batch demo. It reads a `.txt` file, synthesizes each paragraph, and writes numbered WAV files, `manifest.json`, and a styled `report.html` with audio players.
- `screenshots/`: real-run screenshots (JPG), embedded at the end of the root `README.md`.

Start the service, HTTP Bridge, and WebUI in one command:

```powershell
$env:TTS_LAB_ROOT = '<tts-workspace>'
$env:TTS_LF_PYTHON = '<Python>\python.exe'
powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1
```

Then open `http://127.0.0.1:8091/` on the PC, or `http://<PC-LAN-IP>:8091/` on a phone connected to the same network. Append `-Stop` to stop the three processes. See `docs/DEMOS.md` for all demo details.