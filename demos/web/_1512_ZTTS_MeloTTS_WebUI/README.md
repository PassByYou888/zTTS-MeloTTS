# 1512 — zTTS-MeloTTS Responsive WebUI / Mobile Web Demo

## Purpose

Open the same page in a desktop or mobile browser, enter text, and synthesize MeloTTS Chinese speech through the **LingoFuse HTTP Bridge** (`POST /TTS/tts.synthesize`) to the local `TTS` app (`ipc:tts`). The page shows an audio player, duration, synthesis time, RTF, file size, and a download button.

Desktop screenshot: `../../screenshots/1512_webui_desktop.jpg`. Narrow/mobile screenshot: `../../screenshots/1512_webui_mobile.jpg`.

## Files

- `index.html`: single-page UI with inline CSS/JS and no external CDN dependency. Includes sample text, voice `ZH`, speed 0.5-2.0, and error messages. Query parameters `?autosynth=1&autotext=...` can trigger automatic synthesis for screenshots/tests.
- `serve_web_demo.py`: Python standard-library HTTP server (default `0.0.0.0:8091`) providing `/`, `/api/health`, `POST /api/synthesize`, and `GET /audio/<wav>` (Range support).
- `start_web_demo.ps1`: starts `tts_lf_service.py`, `vendor/lingofuse/bridge.py`, and `serve_web_demo.py` in one command; prints local and LAN URLs; `-Stop` stops the three processes started by this repository.

## Start

```powershell
cd <repository>
$env:TTS_LAB_ROOT = '<data-root>'                 # data root with models and worker venv
$env:TTS_LF_PYTHON = '<Python>\python.exe'        # control-process Python (needs flask, requests)
python -m pip install flask requests              # HTTP Bridge dependencies
powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1
```

- Desktop: `http://127.0.0.1:8091/`.
- Phone: connect the phone and PC to the same LAN and open the `http://<PC-LAN-IP>:8091/` address printed by the script.
- Change ports: `start_web_demo.ps1 -WebPort 8092 -BridgePort 8082` (the proxy address automatically follows `-BridgePort`).

## Manual start (without the script)

```powershell
# Terminal 1: service
$env:TTS_LAB_ROOT = '<data-root>'
python -X utf8 tts_lf_service.py --endpoint ipc:tts

# Terminal 2: LingoFuse HTTP Bridge (300-second timeout)
python -X utf8 vendor\lingofuse\bridge.py --endpoint ipc:tts --app TTS --port 8081 --timeout 300000 --no-precheck

# Terminal 3: web server
python -X utf8 demos\web\_1512_ZTTS_MeloTTS_WebUI\serve_web_demo.py --port 8091 --bridge http://127.0.0.1:8081
```

## HTTP request flow

1. Browser sends `POST /api/synthesize` with JSON body `{"text":"...","voice":"ZH","speed":1.0}`.
2. `serve_web_demo.py` forwards it to the LingoFuse HTTP Bridge as `POST http://127.0.0.1:8081/TTS/tts.synthesize` with body `{"text":"...","engine":"melotts","voice":"ZH","speed":1.0}`.
3. The Bridge converts it into a LingoFuse Call to App `TTS` (`ipc:tts`); the worker synthesizes the WAV and returns `audio_path`.
4. The proxy maps the WAV filename to same-origin `/audio/<name>` so the browser can play/download it without exposing local paths or hitting CORS issues.

## Dependencies and troubleshooting

- Service itself: see root `docs/DEPENDENCIES.md` (control-process Python 3.10+, worker Python 3.11 + torch 2.6.0 + pinned dependencies).
- HTTP Bridge: control-process Python needs `flask` and `requests` (tested with Flask 3.1.3 and requests 2.34.2).
- Page displays `LingoFuse Bridge not connected`: confirm `bridge.py` is running and port 8081 is reachable; `/api/health` should return `ok: true`.
- Synthesis fails with `BRIDGE_UNREACHABLE` or timeout: confirm `tts_lf_service.py` is running and that `TTS_LAB_ROOT` and the worker Python/model paths in `config/service.json` are correct. The first model load takes ten seconds or more; the Bridge timeout is set to 300 seconds.
- Phone cannot open the page: confirm the printed LAN IP is correct, Windows Firewall allows inbound Python connections, and the phone and PC are on the same subnet.
- The default web port is 8091 (not 8090) to avoid conflicts with other local services; change it if needed.

## Verified results

- `/api/health`: `ok=true`, `bridge_http=200`, `tts.ping` returns `pong=true`.
- Desktop and narrow-screen requests synthesize real 44.1 kHz WAV audio through the Bridge and return playable audio URLs.
- Screenshots: `demos/screenshots/1512_webui_desktop.jpg` and `demos/screenshots/1512_webui_mobile.jpg`.