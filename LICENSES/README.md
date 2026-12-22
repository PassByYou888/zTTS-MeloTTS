# Third-Party License Texts (LICENSES/)

- `zTTS-MeloTTS-Apache-2.0.txt`: Apache-2.0 license text for this project's code and documentation (identical to the repository root `LICENSE`).
- `MeloTTS-MIT.txt`: MIT license text for the MeloTTS upstream source (https://github.com/myshell-ai/MeloTTS ), Copyright (c) 2024 MyShell.ai.
- `bert-base-multilingual-uncased-Apache-2.0.txt`: Apache-2.0 license text for the offline BERT model (https://huggingface.co/bert-base-multilingual-uncased ).
- `lingofuse-MIT.txt`: MIT license text for LingoFuse (Python and Pascal bindings), Copyright (c) 2026 Lao Zhang.

Model weights and LingoFuse native DLLs are not distributed in the Git repository. Models are downloaded from ModelScope `PassByYou888/tts-lf-melotts`, and DLLs are copied from the local LingoFuse directory by `scripts/fetch_runtime.ps1`. See `THIRD_PARTY_NOTICES.md` for details.