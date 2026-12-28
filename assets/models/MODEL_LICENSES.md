# Translation models and licenses

The translation model files are not stored in the app bundle. They are downloaded from the
GitHub Release `models-v1` of this repository and checked against the SHA-256 and byte size
locked in `assets/models/model_manifest.json`.

| App model | Base model | License | ONNX int8 files source |
|---|---|---|---|
| SMaLL-100 (`small100`) | https://huggingface.co/alirezamsh/small100 | MIT | https://huggingface.co/casawolice/small100-onnx |
| M2M100-418M (`m2m100`) | https://huggingface.co/facebook/m2m100_418M | MIT | https://huggingface.co/Xenova/m2m100_418M |
| Shared tokenizer | M2M-100 vocabulary / SMaLL-100 tokenizer | MIT | https://huggingface.co/casawolice/small100-onnx |

Both models are int8 ONNX exports with encoder and decoder-with-KV-cache. The tokenizer file
`mt-tokenizer.json` is the Hugging Face fast tokenizer shared by both models.

MADLAD-400 3B (Apache-2.0) is not included in this build: its int8 export exceeds the 2 GB
per-file release limit, and this build environment could not verify it on a device.


## Face matching model

| App model | Base model | License | Distribution |
|---|---|---|---|
| AuraFace float16 (`auraface`) | https://huggingface.co/fal/AuraFace-v1 | Apache-2.0 | GitHub Release `model-v2` (backup: Google Drive link in the phase 1 prompt) |

`auraface_float16.tflite` is not stored in the app bundle. The app downloads it on the first
face check and verifies the size (130,432,000 bytes) and SHA-256
(`a02652542e75322f3869f067f2f12cc97c12939c85b63490b84dd19d5d552068`) from
`assets/models/model_manifest.json`. The original ONNX model is a reference only and is not
used in the app.
