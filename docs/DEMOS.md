# Demo 总览（1511 / 1512 / 1513）

本仓库提供 3 个可直接运行的 MeloTTS Demo，统一通过 LingoFuse 的 App `TTS`（端点 `ipc:tts`）合成语音。截图均在真实运行后截取，PNG 已按仓库规范转为 JPG，原图不入库。

## 架构链路

```mermaid
flowchart LR
  P["Pascal CLI 1511 (_1511_ZTTS_MeloTTS_CLI.exe)"] -->|"LingoFuse ipc:tts"| S["tts_lf_service.py (App TTS, ipc:tts)"]
  W["WebUI 1512 (手机 / 电脑浏览器)"] --> H["serve_web_demo.py :8091"]
  H -->|"POST /TTS/tts.synthesize"| B["LingoFuse HTTP Bridge :8081 (vendor/lingofuse/bridge.py)"]
  F["File Batch 1513 (text_file_demo.py)"] -->|"POST /TTS/tts.synthesize"| B
  B --> S
  S --> M["worker: melotts.py + engines/MeloTTS + 本地模型"]
  M --> O["44.1 kHz WAV + report.html / 音频播放"]
```

## 1. Pascal 命令行 Demo（1511）

- 源码：`demos/pascal/_1511_ZTTS_MeloTTS_CLI/ztTTS_MeloTTS_demo_cli.lpr`
- 可执行文件：`demos/pascal/Binary/_1511_ZTTS_MeloTTS_CLI.exe`（需先编译并放 4 个 DLL）
- 用途：验证 Pascal 客户端单元与服务端 10 项自检，拉起服务、合成 WAV、停止服务。
- 常用命令：

```powershell
$env:TTS_LAB_ROOT = '<tts-workspace>'
$env:TTS_LF_PYTHON = '<Python>\python.exe'
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --auto
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --synth --engine=melotts --text="你好，世界"
```

- 实测：`RESULT: 10/10 PASS`，exit 0；合成 6.84 秒 WAV @ 44.1 kHz，synth 11.88 秒，RTF 1.74。
- 详细说明：`demos/pascal/README.md`。

## 2. WebUI / 手机网页 Demo（1512）

- 源码：`demos/web/_1512_ZTTS_MeloTTS_WebUI/`
  - `index.html`：响应式单页（桌面两栏、窄屏单栏），含示例文案、语音/语速、合成按钮、音频播放器、时长/耗时/RTF/文件大小、下载 WAV。
  - `serve_web_demo.py`：Python 标准库 HTTP 服务，提供静态页、`/api/health`、`/api/synthesize`（代理到 LingoFuse HTTP Bridge 的 `POST /TTS/tts.synthesize`）和 `/audio/<wav>`（支持 Range）。
  - `start_web_demo.ps1`：一键启动服务、HTTP Bridge 与 Web 服务器，并打印本机与局域网 URL。
- 启动：

```powershell
$env:TTS_LAB_ROOT = '<tts-workspace>'
$env:TTS_LF_PYTHON = '<Python>\python.exe'
powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1
```

- 电脑访问 `http://127.0.0.1:8091/`；手机与电脑在同一局域网时，用浏览器打开脚本打印的 `http://<电脑局域网IP>:8091/`。
- 停止：在同一条命令末尾加 `-Stop`（或结束 `serve_web_demo.py`、`bridge.py`、`tts_lf_service.py` 进程）。
- 依赖：HTTP Bridge 需要控制进程 Python 安装 `flask` 和 `requests`；Web 服务器本身只用标准库。
- 实测（GPU 环境（CUDA），2026-12-22）：`/api/health` 返回 `ok=true`；桌面端与窄屏页面均成功合成 7.33–7.48 秒 WAV（44.1 kHz），RTF 0.73–0.93，并可在线播放与下载。
- 详细说明：`demos/web/_1512_ZTTS_MeloTTS_WebUI/README.md`。

## 3. 文本文件批量合成 Demo（1513）

- 源码：`demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/`
  - `text_file_demo.py`：读取文本文件，按空行分段（或 `--mode line` 按行），逐段经 LingoFuse HTTP Bridge 合成，输出编号 WAV、`manifest.json` 和自带音频播放器的 `report.html`。
  - `sample_zh.txt`：3 段中文示例文本。
- 启动（需先有服务与 HTTP Bridge，最简单是先运行一次 `start_web_demo.ps1`，或按 `docs/BUILD_AND_RUN.md` 手动启动服务与 Bridge）：

```powershell
$env:TTS_LAB_ROOT = '<tts-workspace>'
python -X utf8 demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\text_file_demo.py `
  --file demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\sample_zh.txt `
  --out-dir <tts-workspace>\out\file_demo_1513
```

- 常用参数：`--mode paragraph|line`、`--voice ZH`、`--speed 1.0`、`--bridge http://127.0.0.1:8081`、`--title "报告标题"`、`--limit 3`。
- 实测（GPU 环境（CUDA），2026-12-22）：3/3 段合成成功，总时长 25.88 秒，服务运行 20.6 秒，平均 RTF 0.80；生成 `01_sample_zh.wav`、`02_sample_zh.wav`、`03_sample_zh.wav`、`manifest.json`、`report.html`。
- 详细说明：`demos/file_batch/_1513_ZTTS_MeloTTS_FileReader/README.md`。

## 截图资产

截图位于 `demos/screenshots/`（JPG，质量 50，无鼠标指针）：

- `1511_pascal_cli.jpg`：Pascal CLI 10/10 PASS 实测输出（1280x590，58,192 B）。
- `1512_webui_desktop.jpg`：WebUI 桌面端合成结果（1440x900，63,115 B）。
- `1512_webui_mobile.jpg`：WebUI 窄屏/手机布局（500x1400，53,288 B）。
- `1513_file_batch.jpg`：文件批处理生成的 `report.html`（1280x900，66,472 B）。