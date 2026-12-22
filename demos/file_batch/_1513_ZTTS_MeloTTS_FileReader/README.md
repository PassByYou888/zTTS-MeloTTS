# 1513 — zTTS-MeloTTS Text-File Batch Synthesis Demo

## Purpose

Reads a text file, calls the LingoFuse HTTP Bridge for each segment to synthesize MeloTTS Chinese speech, and writes numbered WAV files, `manifest.json`, and a self-contained `report.html` (including each segment's text, audio player, duration, synthesis time, RTF, file size, and download button). Useful for batch generation of narration, subtitle voice tracks, and prompts.

Report screenshot: `../../screenshots/1513_file_batch.jpg`.

## Files

- `text_file_demo.py`: Python standard library only; sends POST requests to `http://127.0.0.1:8081/TTS/tts.synthesize` via `urllib`.
- `sample_en.txt`: three English sample paragraphs separated by blank lines.

## Usage

Start the service and HTTP Bridge first. The easiest way is to run the WebUI `start_web_demo.ps1` once (it starts the service, Bridge, and web server), or start the first two processes manually as described in `docs/BUILD_AND_RUN.md`.

```powershell
cd <repository>
$env:TTS_LAB_ROOT = '<data-root>'
python -X utf8 demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\text_file_demo.py `
  --file demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\sample_en.txt `
  --out-dir <data-root>\out\file_demo_1513 `
  --title "zTTS-MeloTTS File Batch Demo"
```

Open `<data-root>\out\file_demo_1513\report.html` to listen and download.

## Options

- `--file`: required input text file; supports UTF-8 (with or without BOM) and GB18030 fallback.
- `--mode paragraph|line`: default `paragraph` splits by blank lines and joins line breaks inside a paragraph with spaces; `line` treats each non-empty line as one segment.
- `--bridge`: default `http://127.0.0.1:8081`.
- `--voice`: default `ZH`.
- `--speed`: default `1.0`, range 0.5-2.0.
- `--title`: report title; defaults to the input filename without extension.
- `--out-dir`: output directory; defaults to `file_demo_<timestamp>` under the service `out_dir`.
- `--limit`: synthesize only the first N segments; default 0 means all.

## Output

- `01_<stem>.wav`, `02_<stem>.wav`, ...: one 44.1 kHz mono WAV per segment.
- `report.html`: styled report page with audio players and metadata (no external dependencies; opens offline).
- `manifest.json`: source file, mode, voice, and each segment's audio path, duration, synthesis time, RTF, file size, and total elapsed time.

## Verified results

- The three English sample paragraphs synthesize successfully; the latest per-segment and total metrics are recorded in `source-data/demo/`.
- Report screenshot: `demos/screenshots/1513_file_batch.jpg`.

## Troubleshooting

- `LingoFuse HTTP Bridge unreachable`: first run `powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1`, or start `tts_lf_service.py` and `vendor\lingofuse\bridge.py` manually.
- If any segment fails, the program exits with a non-zero code and prints the segment number and error details to stderr; `manifest.json` is written only when all segments succeed.
- Long text takes time proportional to the number of segments; the first call includes model loading, and later segments are noticeably faster.