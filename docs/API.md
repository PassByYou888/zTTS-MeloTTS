# zTTS-MeloTTS API 参考

服务在 LingoFuse 上的身份固定为：App 名 `TTS`，默认端点 `ipc:tts`，协议版本 1。所有 API 都使用 LingoFuse Call，请求/响应为 JSON 对象；Pascal 端对应 `clients/pascal/TTS.Client.pas` 与 `TTS.Protocol.pas`。

## 通用信封

- 成功：`{"ok":true,"data":{...}}`
- 失败：`{"ok":false,"error":{"code":"...","message":"..."}}`
- 常见错误码：`UNKNOWN_ENGINE`、`TEXT_EMPTY`、`BAD_REQUEST`、`ENGINE_DISABLED`、`WORKER_FAILED`。

## tts.info

- 请求：`data:{}`
- 返回：`service`（`zTTS-MeloTTS`）、`version`、`protocol`、`app`（`TTS`）、`default_engine`（`melotts`）、`engines_total`（1）、`engines_ready`、`uptime_s`、`synth_count`、`fail_count`、`out_dir`、`python`。

## tts.health

- 请求：`data:{}`
- 返回：`tts.info` 的全部字段，并附加 `engines` 明细。

## tts.list_engines

- 请求：`data:{}`
- 返回：`{"default":"melotts","engines":[{"id":"melotts","title":"...","upstream":"https://github.com/myshell-ai/MeloTTS","license":"MIT","languages":["zh"],"device":"cpu","enabled":true,"python_ok":true,"model_ok":true,"running":false,"status":"stopped|ready|...","default_voice":"ZH","voice_count":1,"notes":"..."}]}`。

## tts.list_voices

- 请求：`data:{"engine":"melotts"}`，`engine` 省略时使用默认引擎。
- 返回：`{"engine":"melotts","default":"ZH","count":1,"voices":[{"id":"ZH","name":"中文女声（ZH）"}]}`。

## tts.synthesize

- 请求：`data:{"text":"你好，世界","engine":"melotts","voice":"ZH","speed":1.0,"out":"可选的 WAV 绝对路径"}`
- `text` 不能为空；`engine` 省略时使用 `melotts`；`voice` 可为空、`ZH` 或说话人名（不区分大小写）；`speed` 默认 1.0；`out` 省略时自动保存到服务 `out_dir`。
- 返回：`{"ok":true,"engine":"melotts","voice":"ZH","audio_path":"...wav","sample_rate":44100,"duration_s":6.819,"channels":1,"synth_s":10.642,"rtf":1.561,"speaker_id":1,"file_bytes":601446,"text_chars":35,"wall_ms":27583.1}`。
- 音频格式：单声道 16-bit PCM WAV，44.1 kHz（MeloTTS 中文模型原生采样率）。

## tts.ping / tts.bye / tts.shutdown

- `tts.ping`：存活检查。
- `tts.bye`：调用方离开登记，不关闭服务。
- `tts.shutdown`：请求服务进程退出（Pascal Demo 的 `--auto` 在结束时调用）。

## LingoFuse 报文示例

```json
{"v":1,"seq":7,"data":{"text":"你好，世界","engine":"melotts","voice":"ZH","speed":1.0}}
```

```json
{"ok":true,"data":{"audio_path":"<tts-workspace>\out\pascal_melotts_demo.wav","engine":"melotts","voice":"ZH","sample_rate":44100,"duration_s":6.819,"channels":1,"synth_s":10.642,"rtf":1.561,"speaker_id":1,"file_bytes":601446,"text_chars":35,"wall_ms":27583.1}}
```

## 通过 LingoFuse HTTP Bridge 访问（网页 / 手机 / 文件批量 Demo）

LingoFuse 随附的 HTTP Bridge（`vendor/lingofuse/bridge.py`）把 HTTP POST 映射为 LingoFuse Call，路由为 `/<app>/<api>`：

- 启动：

```powershell
python -X utf8 vendor\lingofuse\bridge.py --endpoint ipc:tts --app TTS --port 8081 --timeout 300000 --no-precheck
```

- 语音合成：`POST http://127.0.0.1:8081/TTS/tts.synthesize`
  - 请求体（JSON）：`{"text":"你好，世界","engine":"melotts","voice":"ZH","speed":1.0}`，可选 `"out":"<tts-workspace>\out\demo.wav"`。
  - 返回：`tts.synthesize` 的结果信封（包含 `audio_path`、`duration_s`、`synth_s`、`rtf`、`file_bytes` 等）。
- 存活检查：`POST http://127.0.0.1:8081/TTS/tts.ping`，请求体 `{}`。
- 引擎列表：`POST http://127.0.0.1:8081/TTS/tts.list_engines`，请求体 `{}`。
- 音色列表：`POST http://127.0.0.1:8081/TTS/tts.list_voices`，请求体 `{"engine":"melotts"}`。
- CORS 由 Bridge 自动处理；本项目 WebUI 通过同源代理 `serve_web_demo.py` 转发，避免浏览器跨域并方便手机访问。

### WebUI 代理路由（serve_web_demo.py，默认 8091）

- `GET /`：返回响应式单页 `index.html`。
- `GET /api/health`：调用 Bridge 的 `tts.ping`，返回 `ok`、`bridge`、`bridge_http` 等。
- `POST /api/synthesize`：请求体 `{"text":"...","voice":"ZH","speed":1.0}`；服务端补全 `"engine":"melotts"` 后 POST 到 Bridge 的 `/TTS/tts.synthesize`，返回结果并追加 `audio_url`（同源 `/audio/<文件名>`）与 `audio_name`。
- `GET /audio/<name>.wav`：从服务 `out_dir` 提供 WAV，支持 `Range`（206 Partial Content），供音频播放器拖动与下载。
- 所有音频文件名做白名单校验，仅允许 `out_dir` 下的字母/数字/`._-` 文件名，防止路径穿越。

## 引擎配置（config/service.json）

- 唯一引擎 `melotts`：`enabled=true`，`adapter=melotts`，`device=cpu`（可改 `cuda`），`language=ZH`，`languages=["zh"]`，`default_voice="ZH"`。
- 运行路径：`python=${TTS_LAB_ROOT}/envs/torchbase/Scripts/python.exe`，`repo_dir=${REPO_ROOT}/engines/MeloTTS`，`model_dir=${TTS_LAB_ROOT}/models/melotts-zh`，`models_root=${TTS_LAB_ROOT}/models`，`bert_multilingual_dir=${TTS_LAB_ROOT}/models/bert-base-multilingual-uncased`。
- 必填文件：`checkpoint.pth`、`config.json`；worker 会把 `bert-base-multilingual-uncased` 的 HuggingFace 加载重定向到本地目录。
