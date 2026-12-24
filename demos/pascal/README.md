# _1511_ZTTS_MeloTTS_CLI — Pascal Command-Line Demo for zTTS-MeloTTS

This demo was copied from `_1500_TTS_CLI` (`tts_demo_cli.lpr`) in `TTSPascal_Demo` and adapted for the single-backend zTTS-MeloTTS project:

- Program and output file names were changed to `_1511_ZTTS_MeloTTS_CLI`.
- `info` and `list_engines` assertions changed from `>= 8` to `>= 1`; `list_voices_melotts`, `synth_melotts`, and `workers_ready` check only the `melotts` backend.
- The default engine is `melotts`, the output WAV is `pascal_melotts_demo.wav`, and the default text is a zTTS-MeloTTS single-backend service test sentence in English.

## Usage

```powershell
$env:TTS_LAB_ROOT = '<data-root>'      # data root that already has models and the venv
$env:TTS_LF_PYTHON = '<Python>\python.exe'
.\_1511_ZTTS_MeloTTS_CLI.exe --auto
.\_1511_ZTTS_MeloTTS_CLI.exe --synth --engine=melotts --text="Hello, world."
```

- `--auto` runs 10 checks: `service_ready`, `client_connect`, `info`, `list_engines`, `list_voices_melotts`, `synth_melotts`, `error_unknown_engine`, `error_empty_text`, `workers_ready`, and `service_stopped`.
- Results are written to `_1511_ZTTS_MeloTTS_CLI_result.json` and `_1511_ZTTS_MeloTTS_CLI_run.log`; the WAV is written to the service `out_dir`.
- Verified on Windows x64 with FPC 3.2.2: `RESULT: 10/10 PASS`, exit 0; evidence is in `source-data/demo/`.
- The README screenshot `demos/screenshots/1511_pascal_cli.jpg` is a terminal-style rendering of this real run output (content from `_1511_ZTTS_MeloTTS_CLI_run.log`).

## Build

See `scripts/build_pascal_demo.ps1` and `docs/BUILD_AND_RUN.md`. Requires FPC 3.2.2, the Z core Pascal units, and the LingoFuse Pascal bindings. The 4 LingoFuse native DLLs must be beside the executable (`scripts/fetch_runtime.ps1` can copy them).

```powershell
powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source <lingofuse-root>\Binary
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
```

## Lazarus + FPC native GUI demos (8, distinct showcase themes)

Besides the CLI self-test, this repository ships eight standalone Lazarus / FPC (LCL) desktop GUI demos built around the **Melo Theatre** theme.

- All eight share one LingoFuse `TTS` / `ipc:tts` endpoint, `TTSGui.Core.pas`, and the same `.lfm` + `.pas` development route, while each has its own palette, gradient header artwork, layout and workflow: 5 core workbenches (Studio / Presets / Batch / Voices / Diag) plus 3 showcase roles for this repository (Story, Duel, ScriptMaker).
- Every form is a complete `.lfm` design file paired with a `.pas` unit holding only event handlers and business logic; `.lfm` and `.pas` are text-edited, then compiled, run, screenshotted and refined without an IDE designer and without batch-creating standard controls at runtime.
- Body text is >= 12pt; each window states brand, purpose and click path at the top; user-visible paths show file names only.
- Sources and Lazarus projects live under `demos\pascal\_<id>_...\`; executables are built into `demos\pascal\Binary\`. Each supports `--auto` (writes `_result.json` / `_run.log`) and `--shot` (`_screen.png`).

- **`_1605_ZTTS_MeloTTS_Studio`** — Bilingual Stage Desk / 双语舞台工作台: Single-sentence voice workbench Click path: edit text -> pick voice/speed -> [Synthesize & Play] -> [Play] / [Open Folder]. Auto: --auto synthesizes the first sample and writes result/log/screenshot.
- **`_1606_ZTTS_MeloTTS_Presets`** — Playbill Presets / 剧目预设柜: Scene preset deck Click path: pick preset -> edit copy -> pick voice/speed -> [Generate Local Dub] -> [Play Last] / [Open Folder]. Auto: --auto loads the first scene and generates it.
- **`_1607_ZTTS_MeloTTS_Batch`** — Rehearsal Queue / 排练台词队列: Batch reading queue Click path: one line per item -> pick voice/speed -> [Start Batch Synthesis] -> queue/log -> [Play Last] / [Open Folder]. Auto: --auto runs the built-in queue.
- **`_1608_ZTTS_MeloTTS_Voices`** — Casting Call / 演员试音间: Voice audition room Click path: pick voice -> edit audition sample -> [Preview Selected Voice] -> [Play Last] / [Open Folder]. Auto: --auto auditions the default voice.
- **`_1609_ZTTS_MeloTTS_Diag`** — Stage Monitor / 舞台健康台: Engine health station Click path: [Run All Checks] -> inspect PASS/FAIL and service info -> optional [Ping]. Auto: --auto runs all 8 checks and screenshots the report.
- **`_1643_ZTTS_MeloTTS_Story`** — Act Storyboard / 三幕剧分镜: Storyboard sequencer Click path: edit script with [Scene] separators -> [Split Scenes] -> [Render All Scenes] -> review timeline/log. Auto: --auto splits and renders three sample scenes.
- **`_1644_ZTTS_MeloTTS_Duel`** — Bilingual Duel / 双语声线对决: A/B voice duel Click path: pick voice A and B -> edit the shared line -> [Start A/B Duel] -> [Play A] / [Play B]. Auto: --auto runs both sides A then B.
- **`_1645_ZTTS_MeloTTS_ScriptMaker`** — Playbill Writer / 剧场文案工坊: Script builder Click path: fill four fields -> [Build Script] -> review/edit preview -> [Synthesize Script] -> play. Auto: --auto fills the sample fields and synthesizes the script.

### Run examples

```powershell
$env:TTS_LAB_ROOT = '<data-root>'
$env:TTS_LF_PYTHON = '<Python>\python.exe'
.\demos\pascal\Binary\_1605_ZTTS_MeloTTS_Studio.exe --auto --shot
.\demos\pascal\Binary\_1606_ZTTS_MeloTTS_Presets.exe --auto --shot
.\demos\pascal\Binary\_1607_ZTTS_MeloTTS_Batch.exe --auto --shot
.\demos\pascal\Binary\_1608_ZTTS_MeloTTS_Voices.exe --auto --shot
.\demos\pascal\Binary\_1609_ZTTS_MeloTTS_Diag.exe --auto --shot
.\demos\pascal\Binary\_1643_ZTTS_MeloTTS_Story.exe --auto --shot
.\demos\pascal\Binary\_1644_ZTTS_MeloTTS_Duel.exe --auto --shot
.\demos\pascal\Binary\_1645_ZTTS_MeloTTS_ScriptMaker.exe --auto --shot
```

### Build

```powershell
pmmake demos\pascal\pmmake.pms --mode=Release
# or one project:
lazbuild.exe demos\pascal\_1605_ZTTS_MeloTTS_Studio\_1605_ZTTS_MeloTTS_Studio.lpi
```

Requires Lazarus 4.8 / FPC 3.2.2, the Z core Pascal units and the LingoFuse Pascal bindings (see `clients\pascal`).
