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
{"ok":true,"data":{"audio_path":"D:\\TTS_Lab\\out\\pascal_melotts_demo.wav","engine":"melotts","voice":"ZH","sample_rate":44100,"duration_s":6.819,"channels":1,"synth_s":10.642,"rtf":1.561,"speaker_id":1,"file_bytes":601446,"text_chars":35,"wall_ms":27583.1}}
```

## 引擎配置（config/service.json）

- 唯一引擎 `melotts`：`enabled=true`，`adapter=melotts`，`device=cpu`，`language=ZH`，`languages=["zh"]`，`default_voice="ZH"`。
- 运行路径：`python=${TTS_LAB_ROOT}/envs/torchbase/Scripts/python.exe`，`repo_dir=${REPO_ROOT}/engines/MeloTTS`，`model_dir=${TTS_LAB_ROOT}/models/melotts-zh`，`models_root=${TTS_LAB_ROOT}/models`，`bert_multilingual_dir=${TTS_LAB_ROOT}/models/bert-base-multilingual-uncased`。
- 必填文件：`checkpoint.pth`、`config.json`；worker 会把 `bert-base-multilingual-uncased` 的 HuggingFace 加载重定向到本地目录。
