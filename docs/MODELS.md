# Model Repository and Download Guide

## 1. Where the models are downloaded from

Model weights are **not distributed in the Git repository**. By default they are downloaded from the dedicated ModelScope repository maintained by the author:

- ModelScope repository: https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts
- File URL template: `https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts/resolve/master/<file path>`
- Repository size: 2 model groups, 8 files, about 1.55 GB
- Upstream sources: `myshell-ai/MeloTTS` (MIT) Chinese model + HuggingFace `bert-base-multilingual-uncased` (Apache-2.0); the ModelScope repository is a collected mirror and claims no new copyright over third-party weights.

## 2. Model manifest and on-disk layout

Manifest file: `config/models.json`. After download, the directory layout is:

- `%TTS_LAB_ROOT%\models\melotts-zh\` (corresponds to the ModelScope repository root, empty prefix)
  - `checkpoint.pth`: 207,770,124 bytes (198.1 MB), SHA256 `a74e9eadffff065c75eb6dfa040efa72cad23e72cfea70d39190bc174fb97093`
  - `config.json`: 2,296 bytes, SHA256 `d58b5acdab89ad2bbd65325affab309ae3cb964834b02f9a60587474e81c8bb9`
- `%TTS_LAB_ROOT%\models\bert-base-multilingual-uncased\` (corresponds to the `bert-base-multilingual-uncased/` subdirectory on ModelScope)
  - `config.json`: 625 bytes
  - `model.safetensors`: 672,247,920 bytes
  - `pytorch_model.bin`: 672,271,273 bytes
  - `tokenizer.json`: 1,715,180 bytes
  - `tokenizer_config.json`: 28 bytes
  - `vocab.txt`: 871,891 bytes

`bert-base-multilingual-uncased` provides BERT features for MeloTTS Chinese-English mixed and English text. The worker loads it from a local path (`bert_multilingual_dir` in `config/service.json`) and does not access HuggingFace at runtime, so offline operation is supported.

## 3. Download and verify commands

Run these from the repository root (only the control-process Python standard library is needed):

```powershell
$env:TTS_LAB_ROOT = (Join-Path (Get-Location) 'data')

# Download all models (.part resume and size checks)
python scripts\download_models.py --hash

# Check local completeness only (no network access; size and SHA256)
python scripts\download_models.py --check --hash
```

Expected output includes:

- `[ OK ] melotts-zh: 2 files, 198.1 MB`
- `[ OK ] bert-base-multilingual-uncased: 6 files, 1.3 GB`
- `2 / 2 models complete, 0 missing files, 0 abnormal files`

If model directories already exist in an existing data root, point `TTS_LAB_ROOT` at it and run `--check --hash`:

```powershell
python scripts\download_models.py --dest <data-root> --check --hash
```

## 4. Download behavior and resume

- `scripts/download_models.py` uses only the Python standard library and builds ModelScope file URLs from `sources.modelscope.repo/revision/prefix` in `config/models.json`.
- Each file is first written to `<filename>.part`; after size verification it is renamed to its final name. If interrupted, running the command again resumes from `.part` when the server supports Range requests.
- `--hash` verifies downloaded files with SHA256; failed files are marked abnormal and removed/re-downloaded.
- Download verification evidence is in `source-data/download_test.log`; all 8/8 files passed checksum verification, and Range requests (`bytes=0-15`) to all 8 ModelScope URLs returned HTTP 200/206.

## 5. How the service references the model directories

Key fields for the `melotts` engine in `config/service.json`:

- `python`: `${TTS_LAB_ROOT}/envs/torchbase/Scripts/python.exe`
- `repo_dir`: `${REPO_ROOT}/engines/MeloTTS` (vendored upstream source; no separate download)
- `model_dir`: `${TTS_LAB_ROOT}/models/melotts-zh`
- `bert_multilingual_dir`: `${TTS_LAB_ROOT}/models/bert-base-multilingual-uncased`
- `language`: `ZH`, `languages`: `["zh"]`, `device`: `cpu` (change to `cuda` for GPU)
- `default_voice`: `ZH`, `voices`: the `ZH` Chinese female voice
- `required_files`: `["checkpoint.pth", "config.json"]`

If you move the models, update `TTS_LAB_ROOT` or the directories in `config/service.json`, then run `tts_lf_service.py --engines` and confirm that `model_ok` is `true`.

## 6. Models and licenses

- MeloTTS upstream code and Chinese model: MIT, from https://github.com/myshell-ai/MeloTTS ; vendored source is in `engines/MeloTTS/`, license text in `LICENSES/MeloTTS-MIT.txt`.
- `bert-base-multilingual-uncased`: Apache-2.0, license text in `LICENSES/bert-base-multilingual-uncased-Apache-2.0.txt`.
- See `THIRD_PARTY_NOTICES.md` for the full third-party notice summary.