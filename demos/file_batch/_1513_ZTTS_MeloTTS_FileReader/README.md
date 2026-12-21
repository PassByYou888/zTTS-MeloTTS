# 1513 — zTTS-MeloTTS 文本文件批量合成 Demo

## 用途

读取一个文本文件，逐段调用 LingoFuse HTTP Bridge 合成 MeloTTS 中文语音，输出编号 WAV、`manifest.json` 与一个自包含的 `report.html`（内含每段文字、音频播放器、时长、耗时、RTF、文件大小、下载按钮）。适合旁白稿、字幕稿、提示音批量生成。

报告页截图见 `../../screenshots/1513_file_batch.jpg`。

## 文件

- `text_file_demo.py`：仅用 Python 标准库；通过 `urllib` 向 `http://127.0.0.1:8081/TTS/tts.synthesize` 发 POST。
- `sample_zh.txt`：3 段中文示例文本（空行分隔）。

## 用法

先启动服务和 HTTP Bridge（最简单：运行一次 WebUI 的 `start_web_demo.ps1`，它会同时启动服务、Bridge 和网页；或者按 `docs/BUILD_AND_RUN.md` 手动启动前两个）。

```powershell
cd <仓库目录>
$env:TTS_LAB_ROOT = '<tts-workspace>'
python -X utf8 demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\text_file_demo.py `
  --file demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\sample_zh.txt `
  --out-dir <tts-workspace>\out\file_demo_1513 `
  --title "zTTS-MeloTTS 文件合成演示"
```

打开 `<tts-workspace>\out\file_demo_1513\report.html` 即可试听与下载。

## 参数

- `--file`：必填，输入文本文件；支持 UTF-8（带/不带 BOM）与 GB18030 回退。
- `--mode paragraph|line`：默认 `paragraph`，按空行分段并把段内换行合并为空格；`line` 表示每个非空行一段。
- `--bridge`：默认 `http://127.0.0.1:8081`。
- `--voice`：默认 `ZH`。
- `--speed`：默认 `1.0`，范围 0.5–2.0。
- `--title`：报告标题；默认是输入文件名（不含扩展名）。
- `--out-dir`：输出目录；默认在服务 `out_dir` 下创建 `file_demo_<时间戳>`。
- `--limit`：最多合成前 N 段，默认 0 表示全部。

## 输出

- `01_<stem>.wav`、`02_<stem>.wav` …：每段一个 44.1 kHz 单声道 WAV。
- `report.html`：带播放器与元数据的报告页（无外部依赖，可离线打开）。
- `manifest.json`：源文件、模式、语音、每段音频路径/时长/耗时/RTF/大小与总耗时。

## 实测（2026-12-22，GPU 环境（CUDA））

- `sample_zh.txt` 共 3 段：01 8.81 秒 / synth 6.81 秒 / RTF 0.77 / 759.0 KB；02 7.93 秒 / synth 6.51 秒 / RTF 0.82 / 683.0 KB；03 9.14 秒 / synth 7.30 秒 / RTF 0.80 / 787.0 KB。
- 汇总：3/3 成功，总时长 25.88 秒，平均 RTF 0.80，服务运行 20.6 秒，exit 0。
- 报告页截图：`demos/screenshots/1513_file_batch.jpg`。

## 排错

- `LingoFuse HTTP Bridge 不可达`：先运行 `powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1`，或手动启动 `tts_lf_service.py` 与 `vendor\lingofuse\bridge.py`。
- 某段失败会返回非零退出码并在 stderr 打印段号与错误详情；`manifest.json` 只在全部段成功后写入。
- 长文本耗时会按段累加；首次调用包含模型加载时间，后续段会明显更快。