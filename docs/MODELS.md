# 模型仓库与下载说明

## 1. 模型从哪里下载

本仓库的模型权重**不随 Git 仓库分发**，默认从作者维护的独立 ModelScope 仓库下载：

- ModelScope 仓库：https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts
- 文件 URL 模板：`https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts/resolve/master/<文件路径>`
- 仓库大小：2 组模型，共 8 个文件，约 1.55 GB
- 上游来源：`myshell-ai/MeloTTS`（MIT）中文模型 + HuggingFace `bert-base-multilingual-uncased`（Apache-2.0）；ModelScope 仓库只做收集与国内镜像，不主张对第三方权重的新增版权

## 2. 模型清单与落盘位置

清单文件：`config/models.json`。下载后目录结构如下：

- `%TTS_LAB_ROOT%\models\melotts-zh\`（对应 ModelScope 仓库根目录，prefix 为空）
  - `checkpoint.pth`：207,770,124 字节（198.1 MB），SHA256 `a74e9eadffff065c75eb6dfa040efa72cad23e72cfea70d39190bc174fb97093`
  - `config.json`：2,296 字节，SHA256 `d58b5acdab89ad2bbd65325affab309ae3cb964834b02f9a60587474e81c8bb9`
- `%TTS_LAB_ROOT%\models\bert-base-multilingual-uncased\`（对应 ModelScope 仓库 `bert-base-multilingual-uncased/` 子目录）
  - `config.json`：625 字节
  - `model.safetensors`：672,247,920 字节
  - `pytorch_model.bin`：672,271,273 字节
  - `tokenizer.json`：1,715,180 字节
  - `tokenizer_config.json`：28 字节
  - `vocab.txt`：871,891 字节

`bert-base-multilingual-uncased` 用于 MeloTTS 中英混合/英文 BERT 特征。worker 通过本地路径加载它（`config/service.json` 的 `bert_multilingual_dir`），不会联网访问 HuggingFace；因此离线环境也能运行。

## 3. 下载与校验命令

在仓库根目录执行（仅需控制进程 Python 标准库）：

```powershell
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')

# 下载全部模型（支持 .part 断点续传、大小校验）
python scripts\download_models.py --hash

# 只检查本地是否完整（不联网下载，校验大小与 SHA256）
python scripts\download_models.py --check --hash
```

预期输出包含：

- `[ OK ] melotts-zh 2 个文件 198.1 MB`
- `[ OK ] bert-base-multilingual-uncased 6 个文件 1.3 GB`
- `模型完整 2 / 2，缺失文件 0，异常文件 0`

已有模型目录（例如作者机器的 `<tts-workspace>`）可以直接把 `TTS_LAB_ROOT` 指向它，再运行 `--check --hash`：

```powershell
python scripts\download_models.py --dest <tts-workspace> --check --hash
```

## 4. 下载原理与断点续传

- `scripts/download_models.py` 仅使用 Python 标准库，按照 `config/models.json` 中的 `sources.modelscope.repo/revision/prefix` 拼接 ModelScope 文件 URL。
- 每个文件先写入 `<文件名>.part`，校验大小后再改名为正式文件；中断后再次运行会从 `.part` 续传（若服务器支持 Range）。
- 支持 `--hash` 对已下载文件做 SHA256 校验；校验失败的文件会标记异常并删除/重下。
- 下载日志证据见 `source-data/download_test.log`；本次实测 8/8 文件校验通过，且对 8 个 ModelScope URL 发送 Range `bytes=0-15` 请求均返回 HTTP 200/206。

## 5. 模型目录如何被服务引用

`config/service.json` 中引擎 `melotts` 的关键字段：

- `python`：`${TTS_LAB_ROOT}/envs/torchbase/Scripts/python.exe`
- `repo_dir`：`${REPO_ROOT}/engines/MeloTTS`（随仓上游源码，不需要下载）
- `model_dir`：`${TTS_LAB_ROOT}/models/melotts-zh`
- `bert_multilingual_dir`：`${TTS_LAB_ROOT}/models/bert-base-multilingual-uncased`
- `language`：`ZH`，`languages`：`["zh"]`，`device`：`cpu`（可改 `cuda`）
- `default_voice`：`ZH`，`voices`：`ZH` 中文女声
- `required_files`：`["checkpoint.pth", "config.json"]`

如果改动了模型存放位置，只需修改 `TTS_LAB_ROOT` 或 `config/service.json` 中的目录，再运行 `tts_lf_service.py --engines` 查看 `model_ok` 是否为 `true`。

## 6. 模型与许可证

- MeloTTS 上游代码与中文模型：MIT，来源 https://github.com/myshell-ai/MeloTTS ；随仓源码位于 `engines/MeloTTS/`，许可原文见 `LICENSES/MeloTTS-MIT.txt`。
- `bert-base-multilingual-uncased`：Apache-2.0，许可原文见 `LICENSES/bert-base-multilingual-uncased-Apache-2.0.txt`。
- 第三方声明汇总见 `THIRD_PARTY_NOTICES.md`。