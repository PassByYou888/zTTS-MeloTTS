# _1511_ZTTS_MeloTTS_CLI — zTTS-MeloTTS 的 Pascal 命令行 Demo

本 Demo 复制自 `TTSPascal_Demo` 的 `_1500_TTS_CLI`（`tts_demo_cli.lpr`），按 zTTS-MeloTTS 单后端项目改写：

- 程序名与输出文件名改为 `_1511_ZTTS_MeloTTS_CLI`。
- `info` 与 `list_engines` 断言从 `>= 8` 改为 `>= 1`；`list_voices_melotts`、`synth_melotts` 与 `workers_ready` 只检查 `melotts` 后端。
- 默认引擎改为 `melotts`，输出 WAV 为 `pascal_melotts_demo.wav`，默认文本改为 zTTS-MeloTTS 单后端服务测试句。

## 用法

```powershell
$env:TTS_LAB_ROOT = '<tts-workspace>'      # 示例：已有模型与 venv 的数据根目录
$env:TTS_LF_PYTHON = '<Python>\python.exe'
.\_1511_ZTTS_MeloTTS_CLI.exe --auto
.\_1511_ZTTS_MeloTTS_CLI.exe --synth --engine=melotts --text="你好，世界"
```

- `--auto` 执行 10 项自检：`service_ready`、`client_connect`、`info`、`list_engines`、`list_voices_melotts`、`synth_melotts`、`error_unknown_engine`、`error_empty_text`、`workers_ready`、`service_stopped`。
- 结果写入 `_1511_ZTTS_MeloTTS_CLI_result.json` 与 `_1511_ZTTS_MeloTTS_CLI_run.log`，WAV 输出到服务 `out_dir`。
- 实测（2026-12-22，GPU 环境（CUDA））：`RESULT: 10/10 PASS`，exit 0；合成 6.84 秒 WAV @ 44.1 kHz，synth 11.88 秒，RTF 1.74；证据在 `source-data/demo/`。
- README 截图 `demos/screenshots/1511_pascal_cli.jpg` 是这次实测输出的终端样式渲染图（内容来自 `_1511_ZTTS_MeloTTS_CLI_run.log`）。

## 编译

见仓库 `scripts/build_pascal_demo.ps1` 与 `docs/BUILD_AND_RUN.md`。需要 FPC 3.2.2、Z 核心 Pascal 单元与 LingoFuse Pascal 绑定；exe 同级需放 4 个 LingoFuse 原生 DLL（`scripts/fetch_runtime.ps1` 可复制）。

```powershell
powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source <lingofuse-root>\Binary
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
```