# 构建与运行（zTTS-MeloTTS）

## 已验证环境（L1 运行级）

- 操作系统：Windows x64（Windows 11，AIBASE5，2026-12-22）。
- 服务控制进程：Python 3.14.7（仅标准库 + 仓库 `vendor/lingofuse`）。
- MeloTTS worker：Python 3.11 虚拟环境，PyTorch 2.6.0 CPU + `requirements/engine-melotts-py311.txt`（MeloTTS 源码随仓 `engines/MeloTTS/`）。
- Pascal 客户端与 Demo：Lazarus 4.8 / FPC 3.2.2 `x86_64-win64/fpc.exe`。
- 未验证：Linux、macOS、ARM、Delphi 运行期（本仓库未宣称 Delphi 支持）；仅 MeloTTS 中文一个后端。

## 第一次准备

1. 选择数据根目录：设置 `TTS_LAB_ROOT`；不设置则使用 `<仓库>\data`。模型放在 `%TTS_LAB_ROOT%\models\melotts-zh` 与 `%TTS_LAB_ROOT%\models\bert-base-multilingual-uncased`，worker 虚拟环境放在 `%TTS_LAB_ROOT%\envs\torchbase`。
2. 下载并校验模型：

```powershell
python scripts\download_models.py --hash
python scripts\download_models.py --check --hash
```

3. 建 worker 环境：

```powershell
python -m venv "%TTS_LAB_ROOT%\envs\torchbase"
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt
```

4. 准备 LingoFuse 原生 DLL：运行 `scripts\fetch_runtime.ps1 -Source <含 4 个 DLL 的目录>`，脚本会把 `LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll` 复制到 `deploy\`；编译好的 Demo 运行时需要这 4 个 DLL 放在 exe 同级目录（`demos\pascal\Binary\`）。

## 服务端自检

```powershell
python -X utf8 tts_lf_service.py --engines
python -X utf8 tts_lf_service.py --selftest --engine melotts --text "你好，这是 zTTS-MeloTTS 的自检。"
```

- `--engines` 应只显示 1 个引擎：`melotts`，且 `python_ok=true`、`model_ok=true`。
- `--selftest` 返回 JSON 中应有 `"ok": true` 和 `audio_path`；首次合成包含模型加载，耗时约 25 秒左右。

## 编译 Pascal Demo（FPC 3.2.2）

```powershell
powershell -ExecutionPolicy Bypass -File scripts\build_pascal_demo.ps1
```

或手动执行：

```powershell
& 'C:\lazarus\fpc\3.2.2\bin\x86_64-win64\fpc.exe' -Mdelphi `
  -Fu"<仓库>\clients\pascal" `
  -Fu'X:\' `
  -Fu'X:\LingoFuse\pascal' `
  -FU"<仓库>\Temp\dcu" `
  -o"<仓库>\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe" `
  "<仓库>\demos\pascal\_1511_ZTTS_MeloTTS_CLI\ztTTS_MeloTTS_demo_cli.lpr"
```

- 若 Z 系核心 Pascal 单元不在 `X:\`，可改成 `C:\zc\rootlink` 与 `C:\zc\rootlink\LingoFuse\pascal` 等实际挂载路径。
- 编译输出 exe 的 `Binary\` 目录需存在 4 个 LingoFuse 原生 DLL。

## 运行 Pascal Demo

```powershell
$env:TTS_LF_PYTHON = 'C:\Python314\python.exe'
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --auto
.\demos\pascal\Binary\_1511_ZTTS_MeloTTS_CLI.exe --synth --engine=melotts --text="你好，世界"
```

- `--auto`：拉起服务、执行 10 项检查、停止服务；10/10 PASS 时退出码 0。
- 结果写入 exe 同级的 `_1511_ZTTS_MeloTTS_CLI_result.json` 与 `_1511_ZTTS_MeloTTS_CLI_run.log`，WAV 默认在服务 `out_dir\pascal_melotts_demo.wav`。
- Demo 通过向上查找父目录或 `TTS_LF_ROOT` 找到仓库根目录的 `tts_lf_service.py`；`TTS_LF_PYTHON` 指定控制进程 Python，未设置时尝试 `C:\Python314\python.exe` 等候选。

## 服务启动脚本

```powershell
powershell -ExecutionPolicy Bypass -File scripts\start_service.ps1 -Foreground
```

常驻服务会注册 LingoFuse App `TTS` 与端点 `ipc:tts`，直到收到 `tts.shutdown` 或进程结束。

## 本次交付的实测输出（节选）

- `source-data/demo/_1511_ZTTS_MeloTTS_CLI_result.json`：`"passed":10,"total":10,"ok":true`；合成音频 6.819 秒、44.1 kHz、601,446 字节、`synth_s=10.642`、`rtf=1.561`。
- 服务自检：`ok: true`，合成音频 4.822 秒、44.1 kHz、425,318 字节、`synth_s=9.146`、`rtf=1.897`。
- `source-data/download_test.log`：对 `D:\TTS_Lab` 校验 2/2 模型、8/8 文件 SHA256 通过（`check exit=0`）。
