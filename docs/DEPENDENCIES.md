# 依赖包与 CPU / GPU 运行说明

本页回答三个问题：这个项目需要哪些 Python 依赖包、CPU 能不能跑、GPU 能不能跑、怎么装。

## 1. 三层 Python 环境

`zTTS-MeloTTS` 的进程分成三层，依赖是分开的，不要把它们装进同一个环境里互相污染。

1. **控制进程与工具脚本**（仓库根目录 `tts_lf_service.py`、`download_models.py`、`src/ttslf/`）
   - 只需要 Python 标准库和随仓的 `vendor/lingofuse/` Python 绑定。
   - 需要 Python 3.10 或更新版本；本仓库在 Windows x64 上用 Python 3.14.7 实测通过。
   - 通过 `tts_lf_service.py` 调用 `deploy/` 下的原生 DLL（`LingoFuse64.dll`、`z_ipc_64.dll`、`mimalloc64.dll`、`mimalloc-redirect.dll`），DLL 不随 Git 分发，用 `scripts/fetch_runtime.ps1` 获取。
2. **MeloTTS worker 推理环境**（`src/ttslf/workers/melotts.py`）
   - Python 3.11；本仓库在 Windows x64 上用 Python 3.11.18 + `torch 2.6.0` 实测通过。
   - 位置由 `config/service.json` 的 `engines.melotts.python` 指向，默认是 `${TTS_LAB_ROOT}/envs/torchbase/Scripts/python.exe`。
   - 需要 PyTorch + PyTorch Audio，以及 `requirements/engine-melotts-py311.txt` 里锁定的其余 97 个包。
3. **LingoFuse HTTP Bridge 与可选 Demo**（`vendor/lingofuse/bridge.py`、WebUI 代理、文件批处理 Demo）
   - HTTP Bridge 需要 `flask` 与 `requests`（在控制进程 Python 里安装；本仓库实测 Flask 3.1.3、requests 2.34.2）。
   - WebUI 的 `serve_web_demo.py` 与文件批处理 `text_file_demo.py` 只用 Python 标准库。
   - 安装命令：`python -m pip install flask requests`。
   - Pascal Demo 不需要 Flask/requests；只用控制进程 Python 拉起服务。

## 2. worker 依赖都做什么

完整锁定清单见 `requirements/engine-melotts-py311.txt`，要点如下。

- **PyTorch 运行时**：`torch==2.6.0`、`torchaudio==2.6.0`，**故意不写进锁定文件**，需要按 CPU 或 GPU 二选一先装，见下一节。
- **文本与多语言前端**：`transformers==4.27.4`、`tokenizers==0.13.3`、`cn2an==0.5.24`、`pypinyin==0.56.0`、`jieba==0.42.1`、`g2p-en==2.1.0`、`eng_to_ipa==0.0.2`、`g2pkk==0.1.2`、`fugashi==1.3.0`、`unidic-lite==1.0.8`、`mecab-python3==1.0.9`、`jaconv==0.5.0`、`pykakasi==2.2.1`、`langid==1.1.6`、`num2words==0.5.14`、`anyascii==0.3.3`、`Unidecode==1.4.0` 等；负责中文/英文/日文文本规范化与音素转换。
- **音频读写与重采样**：`soundfile==0.14.0`、`librosa==0.9.1`、`pydub==0.25.1`、`audioread==3.1.0`、`resampy==0.4.3`、`numba==0.68.1`、`llvmlite==0.50.0`、`scipy==1.17.1`、`numpy==2.4.6`；负责 WAV 输出、STFT 与重采样。
- **模型与缓存基础库**：`huggingface_hub==0.36.2`、`cached_path==1.8.10`、`filelock==3.32.7`、`fsspec==2026.9.0`、`PyYAML==6.0.5`、`requests==2.34.2`、`tqdm==4.70.2` 等。
- **MeloTTS 上游自带接口**：`engines/MeloTTS` 是随仓源码（MIT），**不需要 `pip install melo` 或联网克隆仓库**；仅对 `melo/text/__init__.py` 做了按语言按需导入 BERT 的本地精简。
- **BERT 本地加载**：`transformers` 通过本地目录 `bert-base-multilingual-uncased` 加载，不访问 HuggingFace。

## 3. CPU 可以运行吗？可以，已验证

可以，默认配置就是 CPU（`config/service.json` 的 `device` 为 `cpu`）。在 TestHost-5（Windows x64）实测：

- worker 环境：Python 3.11.18 + `torch 2.6.0`（CPU wheel 亦可；本机安装的是 `2.6.0+cu124`，在 CPU 模式下同样运行）。
- 自检命令：`python -X utf8 tts_lf_service.py --selftest --engine melotts --text "..."`。
- 实测结果：`ok=true`，输出 44.1 kHz 单声道 WAV，长句 RTF 约 0.7–1.9（取决于文本长度与机器负载）；Pascal Demo 10/10 PASS。
- 无 GPU 的机器完全可用，只是首次加载模型需要十几秒，合成速度取决于 CPU。

## 4. GPU 可以运行吗？可以，已验证

可以。本仓库走 PyTorch，worker 会把 `config/service.json` 里的 `device` 传给 `melo.api.TTS(..., device=...)`；填 `cuda` 或 `cuda:0` 即可使用 NVIDIA GPU。在 TestHost-5（独立 NVIDIA GPU，CUDA 12.6 驱动，`torch 2.6.0+cu124`）实测：

- `torch.cuda.is_available()` 为 `True`。
- 将配置中的 `device` 改为 `cuda` 后执行同一段 28 字自检：`ok=true`，sample_rate 44100，duration_s 3.568，synth_s 7.148，RTF 2.003；同一轮 CPU 对照为 duration_s 3.533，synth_s 8.527，RTF 2.414。
- NVIDIA GPU 属于较老的推理卡，本机单句短文本下 GPU 相对 CPU 只有温和提升，因此**默认仍选 CPU**（兼容性最好、显存占用最低）；有较新 GPU 或批量长文本时再切 `cuda`。
- 显存建议至少 4 GB（模型权重约 200 MB + 离线 BERT 约 1.3 GB 文件，实际占用依 batch/文本长度变化）。

切 GPU 的步骤：

1. 确认 NVIDIA 驱动可用；驱动需求由 CUDA 12.4 运行库决定。
2. 在 worker 环境安装 CUDA 版 PyTorch：

```powershell
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cu124
```

3. 把 `config/service.json` 中 `engines.melotts.device` 从 `cpu` 改为 `cuda`（或 `cuda:0`）。
4. 运行 `python -X utf8 tts_lf_service.py --selftest --engine melotts --text "你好，这是 GPU 自检。"` 验证 `ok=true`。
5. 想切回 CPU，把 `device` 改回 `cpu` 即可，不需要换依赖文件（CUDA 版 torch 在 CPU 模式下也能运行）。

## 5. 新机器从零安装（CPU 推荐）

前提：Windows x64、Python 3.11（用于 worker）以及 Python 3.10+（用于控制进程）；安装 Git 或直接下载仓库 zip。

```powershell
cd <仓库目录>
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')
python scripts\download_models.py --hash

# 控制进程 Python 安装 HTTP Bridge 可选依赖
python -m pip install flask requests

# worker venv（Python 3.11）
<Python>\python.exe -m venv "%TTS_LAB_ROOT%\envs\torchbase"
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install --upgrade pip
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install torch==2.6.0 torchaudio==2.6.0 --index-url https://download.pytorch.org/whl/cpu
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -m pip install -r requirements\engine-melotts-py311.txt

# 验证依赖与服务
& "%TTS_LAB_ROOT%\envs\torchbase\Scripts\python.exe" -c "import torch, torchaudio, transformers, librosa, soundfile; print(torch.__version__, transformers.__version__)"
python -X utf8 tts_lf_service.py --engines
python -X utf8 tts_lf_service.py --selftest --engine melotts
```

如果 `<Python>` 不存在，把上面的路径替换为本机 Python 3.11 的 `python.exe`。`config/service.json` 里的 `python` 默认指向 `${TTS_LAB_ROOT}\envs\torchbase\Scripts\python.exe`，不需要改路径。

## 6. 常见问题

- **`ModuleNotFoundError: No module named 'torch'` 或 `transformers`**：说明 `config/service.json` 指向的 worker Python 没装依赖，检查 `python` 路径并用该解释器执行 `pip install`。
- **`ModuleNotFoundError: No module named 'flask'`**：这是 HTTP Bridge 的依赖，装到启动 `bridge.py` 的控制进程 Python：`python -m pip install flask requests`。
- **`Missing deploy\LingoFuse64.dll`**：运行 `powershell -ExecutionPolicy Bypass -File scripts\fetch_runtime.ps1 -Source <lingofuse-root>\Binary`（或把 4 个 DLL 放入 `deploy\`）。
- **模型缺失或校验失败**：运行 `python scripts\download_models.py --check --hash` 定位缺失/异常文件，再 `--hash` 重下；详细说明见 `docs/MODELS.md`。
- **`torch.cuda.is_available()` 为 False**：确认装的是 `cu124` wheel、驱动正常且 `device` 已改为 `cuda`；CPU 模式不受影响。
- **端口被占用**：WebUI 默认端口为 8091，HTTP Bridge 默认 8081；可以用 `-WebPort`、`-BridgePort` 或 `serve_web_demo.py --port` 修改（本机 8090 可能被其他 ASR 服务占用）。