# zTTS-MeloTTS API Reference

The service identity on LingoFuse is fixed: App name `TTS`, default endpoint `ipc:tts`, protocol version 1. All APIs use LingoFuse Call with JSON object requests and responses. The Pascal side corresponds to `clients/pascal/TTS.Client.pas` and `TTS.Protocol.pas`.

## Common envelope

- Success: `{"ok":true,"data":{...}}`
- Failure: `{"ok":false,"error":{"code":"...","message":"..."}}`
- Common error codes: `UNKNOWN_ENGINE`, `TEXT_EMPTY`, `BAD_REQUEST`, `ENGINE_DISABLED`, `WORKER_FAILED`.

## tts.info

- Request: `data:{}`
- Response: `service` (`zTTS-MeloTTS`), `version`, `protocol`, `app` (`TTS`), `default_engine` (`melotts`), `engines_total` (1), `engines_ready`, `uptime_s`, `synth_count`, `fail_count`, `out_dir`, `python`.

## tts.health

- Request: `data:{}`
- Response: all `tts.info` fields plus an `engines` detail list.

## tts.list_engines

- Request: `data:{}`
- Response: `{"default":"melotts","engines":[{"id":"melotts","title":"...","upstream":"https://github.com/myshell-ai/MeloTTS","license":"MIT","languages":["zh"],"device":"cpu","enabled":true,"python_ok":true,"model_ok":true,"running":false,"status":"stopped|ready|...","default_voice":"ZH","voice_count":1,"notes":"..."}]}`.

## tts.list_voices

- Request: `data:{"engine":"melotts"}`; when `engine` is omitted, the default engine is used.
- Response: `{"engine":"melotts","default":"ZH","count":1,"voices":[{"id":"ZH","name":"Chinese female voice (ZH)"}]}`.

## tts.synthesize

- Request: `data:{"text":"Hello, world.","engine":"melotts","voice":"ZH","speed":1.0,"out":"optional absolute WAV path"}`
- `text` must not be empty; `engine` defaults to `melotts`; `voice` may be empty, `ZH`, or a speaker name (case-insensitive); `speed` defaults to 1.0; if `out` is omitted, the file is saved under the service `out_dir`.
- Response: `{"ok":true,"engine":"melotts","voice":"ZH","audio_path":"...wav","sample_rate":44100,"duration_s":6.819,"channels":1,"synth_s":10.642,"rtf":1.561,"speaker_id":1,"file_bytes":601446,"text_chars":35,"wall_ms":27583.1}`.
- Audio format: mono 16-bit PCM WAV, 44.1 kHz (native sample rate of the MeloTTS Chinese model).

## tts.ping / tts.bye / tts.shutdown

- `tts.ping`: liveness check.
- `tts.bye`: caller leave registration; does not stop the service.
- `tts.shutdown`: requests the service process to exit (the Pascal demo `--auto` calls it at the end).

## LingoFuse message examples

```json
{"v":1,"seq":7,"data":{"text":"Hello, world.","engine":"melotts","voice":"ZH","speed":1.0}}
```

```json
{"ok":true,"data":{"audio_path":"<data-root>/out/pascal_melotts_demo.wav","engine":"melotts","voice":"ZH","sample_rate":44100,"duration_s":6.819,"channels":1,"synth_s":10.642,"rtf":1.561,"speaker_id":1,"file_bytes":601446,"text_chars":35,"wall_ms":27583.1}}
```

## Access through the LingoFuse HTTP Bridge (web / mobile / file-batch demos)

The HTTP Bridge bundled with LingoFuse (`vendor/lingofuse/bridge.py`) maps HTTP POST to LingoFuse Call with route `/<app>/<api>`:

- Start:

```powershell
python -X utf8 vendor\lingofuse\bridge.py --endpoint ipc:tts --app TTS --port 8081 --timeout 300000 --no-precheck
```

- Speech synthesis: `POST http://127.0.0.1:8081/TTS/tts.synthesize`
  - Request body (JSON): `{"text":"Hello, world.","engine":"melotts","voice":"ZH","speed":1.0}`, optional `"out":"<data-root>/out/demo.wav"`.
  - Response: the `tts.synthesize` result envelope (including `audio_path`, `duration_s`, `synth_s`, `rtf`, `file_bytes`, etc.).
- Liveness check: `POST http://127.0.0.1:8081/TTS/tts.ping`, body `{}`.
- Engine list: `POST http://127.0.0.1:8081/TTS/tts.list_engines`, body `{}`.
- Voice list: `POST http://127.0.0.1:8081/TTS/tts.list_voices`, body `{"engine":"melotts"}`.
- CORS is handled by the Bridge. This project's WebUI proxies requests through the same-origin `serve_web_demo.py` to avoid browser CORS issues and simplify phone access.

### WebUI proxy routes (serve_web_demo.py, default 8091)

- `GET /`: serves the responsive single-page `index.html`.
- `GET /api/health`: calls the Bridge `tts.ping` and returns `ok`, `bridge`, `bridge_http`, and related fields.
- `POST /api/synthesize`: request body `{"text":"...","voice":"ZH","speed":1.0}`; the server adds `"engine":"melotts"` and posts to the Bridge `/TTS/tts.synthesize`, returning the result plus `audio_url` (same-origin `/audio/<filename>`) and `audio_name`.
- `GET /audio/<name>.wav`: serves WAV files from the service `out_dir` with `Range` support (206 Partial Content) for seeking and downloading.
- Audio filenames are whitelist-checked to letters, digits, `.`, `_`, and `-` under `out_dir` to prevent path traversal.

## Engine configuration (config/service.json)

- Single engine `melotts`: `enabled=true`, `adapter=melotts`, `device=cpu` (change to `cuda` for GPU), `language=ZH`, `languages=["zh"]`, `default_voice="ZH"`.
- Runtime paths: `python=${TTS_LAB_ROOT}/envs/torchbase/Scripts/python.exe`, `repo_dir=${REPO_ROOT}/engines/MeloTTS`, `model_dir=${TTS_LAB_ROOT}/models/melotts-zh`, `models_root=${TTS_LAB_ROOT}/models`, `bert_multilingual_dir=${TTS_LAB_ROOT}/models/bert-base-multilingual-uncased`.
- Required files: `checkpoint.pth`, `config.json`; the worker redirects HuggingFace loading of `bert-base-multilingual-uncased` to the local directory.