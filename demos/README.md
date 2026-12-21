# Demo 目录

zTTS-MeloTTS 提供 3 个 Demo，统一通过 LingoFuse `TTS` 应用（端点 `ipc:tts`）合成 44.1 kHz 中文语音。

- `pascal/_1511_ZTTS_MeloTTS_CLI/`：Pascal 命令行客户端 Demo，10 项自检（`--auto`），同时验证服务端与 Pascal 客户端。说明见 `pascal/README.md`。
- `web/_1512_ZTTS_MeloTTS_WebUI/`：响应式网页/手机 Demo。手机与电脑浏览器打开同一页输入文字，经 LingoFuse HTTP Bridge 的 `POST /TTS/tts.synthesize` 合成、试听和下载 WAV。说明见 `web/_1512_ZTTS_MeloTTS_WebUI/README.md`。
- `file_batch/_1513_ZTTS_MeloTTS_FileReader/`：文本文件批量合成 Demo。读取 `.txt` 文件逐段合成，输出编号 WAV、`manifest.json` 和带播放器的 `report.html`。说明见 `file_batch/_1513_ZTTS_MeloTTS_FileReader/README.md`。
- `screenshots/`：真实运行截图（JPG）。这些图也嵌入根 `README.md` 末尾。

## 一键启动 WebUI（同时启动服务与 HTTP Bridge）

```powershell
$env:TTS_LAB_ROOT = '<tts-workspace>'
$env:TTS_LF_PYTHON = '<Python>\python.exe'
powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1
```

脚本会依次确保以下进程运行：`tts_lf_service.py`（App `TTS`，`ipc:tts`）、`vendor/lingofuse/bridge.py`（HTTP Bridge，默认 8081，超时 300 秒）、`serve_web_demo.py`（网页服务，默认 8091）。脚本会打印本机和局域网访问地址，手机连接同一 Wi-Fi 后用浏览器打开局域网地址即可。附加 `-Stop` 可停止这三个进程。

更详细的依赖、CPU/GPU、模型下载与启动说明见 `docs/DEPENDENCIES.md`、`docs/MODELS.md`、`docs/BUILD_AND_RUN.md`，三个 Demo 的完整说明见 `docs/DEMOS.md`。