# Third-Party Notices

Original code and documentation in zTTS-MeloTTS (`tts_lf_service.py`, `src/ttslf/`, the `TTS.*.pas` units and demo under `clients/pascal/` and `demos/pascal/`, `scripts/`, and `docs/`) are released under Apache-2.0; see `LICENSE`. The repository was derived from the single-backend (MeloTTS) runtime portion of TTS-LF 0.1.0, and the Pascal demo was copied from the author's `TTSPascal_Demo` and adapted to a single backend.

## 1. Third-party source included in the repository

- **MeloTTS upstream source `engines/MeloTTS/` (90 files):** from https://github.com/myshell-ai/MeloTTS , Copyright (c) 2024 MyShell.ai, MIT license; the full license text is in `LICENSES/MeloTTS-MIT.txt`. Local modification: `get_bert` in `melo/text/__init__.py` imports BERT modules lazily by current language to avoid import failures on Windows when Japanese/Korean/French/Spanish dependencies are not installed; this only serves the Chinese `ZH` / `ZH_MIX_EN` paths. All other files are upstream copies.
- **LingoFuse Python binding `vendor/lingofuse/`:** from the LingoFuse project, MIT license, Copyright (c) 2026 Lao Zhang. Only Python source is included so the service process can call the LingoFuse native DLLs. It is unmodified; the full license text is in `LICENSES/lingofuse-MIT.txt`.
- **LingoFuse Pascal bindings `clients/pascal/lingofuse_import.pas` and `lingofuse_helper.pas`:** same MIT license and origin as above.
- **Pascal client and demo units `clients/pascal/TTS.*.pas` and `demos/pascal/_1511_ZTTS_MeloTTS_CLI/ztTTS_MeloTTS_demo_cli.lpr`:** from this project's TTS-LF / TTSPascal_Demo (Apache-2.0, author), adapted to the single-backend MeloTTS project (the multi-engine assertion was changed to 10 single-engine checks; demo number 1511).

## 2. Binaries and models not distributed in the repository

- **LingoFuse native runtime:** `LingoFuse64.dll`, `z_ipc_64.dll`, `mimalloc64.dll`, and `mimalloc-redirect.dll`; `scripts/fetch_runtime.ps1` copies them from the local LingoFuse distribution directory, and they are not committed to Git. LingoFuse is MIT; mimalloc is MIT (https://github.com/microsoft/mimalloc).
- **MeloTTS Chinese model:** upstream myshell-ai/MeloTTS-Chinese (MIT), `checkpoint.pth` (207,770,124 bytes) and `config.json`; weights come from the public mirror of https://huggingface.co/myshell-ai/MeloTTS-Chinese .
- **Offline BERT `bert-base-multilingual-uncased`:** upstream https://huggingface.co/bert-base-multilingual-uncased , Apache-2.0; full license text is in `LICENSES/bert-base-multilingual-uncased-Apache-2.0.txt`. The worker loads it through a local path mapping and does not access HuggingFace at runtime.
- **Default download source:** dedicated ModelScope repository `PassByYou888/tts-lf-melotts` (https://www.modelscope.cn/models/PassByYou888/tts-lf-melotts ), collected as a convenient mirror; no new copyright is claimed over third-party weights. Redistributions must retain upstream licenses and attribution.
- **Model downloader:** `download_models.py` and `scripts/download_models.py` use only the Python standard library; `config/models.json` records the byte size and SHA256 of every runtime file.

## 3. Third-party runtime dependencies (not distributed in the repository)

- PyTorch 2.6.0 / torchaudio 2.6.0 (BSD-3-Clause, https://github.com/pytorch/pytorch ); the full list of other Python dependencies (cn2an, pypinyin, jieba, transformers 4.27.4, librosa, soundfile, etc.) is in `requirements/engine-melotts-py311.txt`.
- Python, Lazarus/FPC, and the Z core library (Z.Core and related units) follow their respective upstream licenses; the complete Z core source copy is bundled in demos\pascal\zcore; this repository does not distribute the FPC compiler.
- PowerShell scripts copy the runtime and build the demo; they depend only on Windows PowerShell.

## 4. Notes

- If you use the models or their mirrors in a commercial product, verify your obligations under the upstream MeloTTS (MIT) and bert-base-multilingual-uncased (Apache-2.0) licenses; see the full texts in `LICENSES/` for attribution requirements.