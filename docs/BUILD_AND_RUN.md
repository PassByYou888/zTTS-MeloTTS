# 构建与运行（zTTS-MeloTTS）

本页覆盖从零准备、模型下载、CPU/GPU worker 安装、服务与 HTTP Bridge 启动、三个 Demo 运行、Pascal 编译与验证。更细的依赖分类与排错见 `docs/DEPENDENCIES.md`，模型细节见 `docs/MODELS.md`，Demo 细节见 `docs/DEMOS.md`。

## 已验证环境（L1 运行级）

- 操作系统：Windows x64（Windows 11，GPU 环境（CUDA），2026-12-22）。
- 服务控制进程：Python 3.14.7（标准库 + 仓库 `vendor/lingofuse`）；HTTP Bridge 额外使用 Flask 3.1.3 与 requests 2.34.2。
- MeloTTS worker：Python 3.11.18 虚拟环境，PyTorch 2.6.0（CPU 与 cu124 均实测），`requirements/engine-melotts-py311.txt`；MeloTTS 源码随仓 `engines/MeloTTS/`。
- Pascal 客户端与 Demo：Lazarus 4.8 / FPC 3.2.2 `x86_64-win64/fpc.exe`。
- WebUI / 文件批处理 Demo：Python 标准库 HTTP 服务器 + 本机 Edge 无头浏览器截图验证。
- 未验证：Linux、macOS、ARM、Delphi 运行期（本仓库未宣称 Delphi 支持）；仅 MeloTTS 中文一个后端。

## 第一次准备

1. 选择数据根目录：设置 `TTS_LAB_ROOT`；不设置则使用 `<仓库>\data`。模型放在 `%TTS_LAB_ROOT%\models\melotts-zh` 与 `%TTS_LAB_ROOT%\models\bert-base-multilingual-uncased`，worker 虚拟环境放在 `%TTS_LAB_ROOT%\envs\torchbase`，输出在 `%TTS_LAB_ROOT%\out`。
2. 下载并校验模型：

```powershell
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
python scripts\download_models.py --hash
python scripts\download_models.py --check --hash
```

3. 建 worker 环境（CPU 默认；GPU 见下一节）：

```powershell
<Python>\python.exe -m venv "%TTS_LAB_ROOT%\envs\torchbase"
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt
```

4. 准备 LingoFuse 原生 DLL：运行 `scripts\fetch_runtime.ps1 -Source <含 4 个 DLL 的目录>`，脚本会把 `LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll` 复制到 `deploy\`；编译好的 Demo 运行时需要这 4 个 DLL 放在 exe 同级目录（`demos\pascal\Binary\`）。

5. HTTP Bridge / WebUI 可选依赖：在控制进程 Python 上安装 `python -m pip install flask requests`。

## GPU（CUDA）配置

1. 把 worker 的 PyTorch 换成 cu124 版：

```powershell
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cu124
```

2. 编辑 `config/service.json`，把 `engines.melotts.device` 从 `cpu` 改为 `cuda`（或 `cuda:0`）。
3. 验证：

```powershell
python -X utf8 tts_lf_service.py --selftest --engine melotts --text "你好，这是 GPU 自检。"
```

返回 JSON 中应有 `"ok": true`。若需恢复 CPU，把 `device` 改回 `cpu` 即可，无需重装依赖。GPU 环境（CUDA） 实测（GPU 环境（CUDA））：GPU synth 7.148 s / RTF 2.003，CPU 对照 synth 8.527 s / RTF 2.414（同为 28 字）。

## 服务端自检与启动

```powershell
python -X utf8 tts_lf_service.py --engines
python -X utf8 tts_lf_service.py --selftest --engine melotts --text "你好，这是 zTTS-MeloTTS 的自检。"

# 前台常驻服务：注册 LingoFuse App TTS，端点 ipc:tts
python -X utf8 tts_lf_service.py --endpoint ipc:tts
# 或脚本
powershell -ExecutionPolicy Bypass -File scripts\start_service.ps1 -Foreground
```

- `--engines` 应只显示 1 个引擎：`melotts`，且 `python_ok=true`、`model_ok=true`。
- `--selftest` 返回 JSON 中应有 `"ok": true` 和 `audio_path`；首次合成包含模型加载，耗时约 25 秒左右。
- 常驻服务会注册 LingoFuse App `TTS` 与端点 `ipc:tts`，直到收到 `tts.shutdown` 或进程结束。

## 启动 LingoFuse HTTP Bridge（给 WebUI / 文件批量 Demo 用）

```powershell
# 需先启动 tts_lf_service.py；Bridge 的 Flask/requests 装在控制进程 Python
python -X utf8 vendor\lingofuse\bridge.py --endpoint ipc:tts --app TTS --port 8081 --timeout 300000 --no-precheck
```

- Bridge 监听 `http://0.0.0.0:8081/`，路由为 `/<app>/<api>`，即 `POST http://127.0.0.1:8081/TTS/tts.synthesize`。
- 请求体直接是合成参数 JSON，例如 `{"text":"你好，世界","engine":"melotts","voice":"ZH","speed":1.0}`。
- `--timeout 300000` 表示 300 秒调用超时，避免首次加载模型被默认 5 秒超时打断。
- 验证：`Invoke-WebRequest http://127.0.0.1:8081/TTS/tts.ping -Method Post -ContentType 'application/json' -Body '{}'` 应返回 `"ok":true`。

## 启动 WebUI / 手机网页 Demo（1512）

一键启动服务 + Bridge + Web 服务器：

```powershell
$env:TTS_LAB_ROOT = '<tts-workspace>'
$env:TTS_LF_PYTHON = '<Python>\python.exe'
powershell -ExecutionPolicy Bypass -File demos\web\_1512_ZTTS_MeloTTS_WebUI\start_web_demo.ps1
```

- 本机：`http://127.0.0.1:8091/`；手机同一局域网：`http://<电脑局域网IP>:8091/`（脚本会打印地址）。
- 停止：命令末尾加 `-Stop`。
- 手动分三个终端启动见 `demos/web/_1512_ZTTS_MeloTTS_WebUI/README.md`。
- Web 服务器 `serve_web_demo.py` 默认监听 `0.0.0.0:8091`；`/api/synthesize` 代理到 Bridge，`/audio/<wav>` 提供带 Range 的 WAV 播放/下载。

## 运行文本文件批量 Demo（1513）

服务和 Bridge 运行时执行：

```powershell
python -X utf8 demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\text_file_demo.py `
  --file demos\file_batch\_1513_ZTTS_MeloTTS_FileReader\sample_zh.txt `
  --out-dir <tts-workspace>\out\file_demo_1513 --title "zTTS-MeloTTS 文件合成演示"
```

输出 `01_sample_zh.wav`、`02_sample_zh.wav`、`03_sample_zh.wav`、`manifest.json`、`report.html`。其它参数见该目录 `README.md`。

## 编译 Pascal Demo（FPC 3.2.2）

```powershell
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
```

或手动执行：

```powershell
& '<Lazarus>\fpc\3.2.2\bin\x86_64-win64\fpc.exe' -Mdelphi `
  -Fu"<仓库>\clients\pascal" `
  -Fu'<core-lib>' `
  -Fu'<lingofuse-root>\pascal' `
  -FU"<仓库>\Temp\dcu" `
  -o"<仓库>\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe" `
  "<仓库>\demos\pascal\_1511_ZTTS_MeloTTS_CLI\ztTTS_MeloTTS_demo_cli.lpr"
```

- 若 Z 系核心 Pascal 单元不在 `<core-lib>`，可改成 `<workspace>\rootlink` 与 `<workspace>\rootlink\LingoFuse\pascal` 等实际挂载路径。
- 编译输出 exe 的 `Binary\` 目录需存在 4 个 LingoFuse 原生 DLL。

## 运行 Pascal Demo（1511）

```powershell
$env:TTS_LF_PYTHON = '<Python>\python.exe'
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --auto
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --synth --engine=melotts --text="你好，世界"
```

- `--auto`：拉起服务、执行 10 项检查、停止服务；10/10 PASS 时退出码 0。
- 结果写入 exe 同级的 `_1511_ZTTS_MeloTTS_CLI_result.json` 与 `_1511_ZTTS_MeloTTS_CLI_run.log`，WAV 默认在服务 `out_dir\pascal_melotts_demo.wav`。
- Demo 通过向上查找父目录或 `TTS_LF_ROOT` 找到仓库根目录的 `tts_lf_service.py`；`TTS_LF_PYTHON` 指定控制进程 Python，未设置时尝试 `<Python>\python.exe` 等候选。

## 本次交付的实测输出（节选）

- `source-data/demo/_1511_ZTTS_MeloTTS_CLI_result.json`：`"passed":10,"total":10,"ok":true`；合成音频 6.819 秒、44.1 kHz、601,446 字节、`synth_s=10.642`、`rtf=1.561`。本轮复测：6.84 秒、603,494 字节、`synth_s=11.88`、`rtf=1.74`。
- CPU 服务自检：`ok:true`，28 字 duration 3.533 秒、synth 8.527 秒、RTF 2.414。
- CUDA 服务自检（`device=cuda`）：`ok:true`，28 字 duration 3.568 秒、synth 7.148 秒、RTF 2.003。
- WebUI：`/api/health` `ok=true`；桌面/窄屏真实合成 7.33–7.48 秒 WAV，RTF 0.73–0.93；60 字请求合成 7.832 秒、RTF 1.574。
- 文件批处理：3/3 段成功，总时长 25.88 秒，平均 RTF 0.80，耗时 20.6 秒。
- `source-data/download_test.log`：对 `<tts-workspace>` 校验 2/2 模型、8/8 文件 SHA256 通过（`check exit=0`）。