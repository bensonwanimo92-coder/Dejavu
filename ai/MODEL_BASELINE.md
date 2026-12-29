# Ask Wanimoo model baseline

## Integrated baseline

Use the existing project-owned model in
[bensonwanimo92-coder/Bot.py](https://github.com/bensonwanimo92-coder/Bot.py),
branch `ask-wanimoo-ai`, rather than introducing a separate Qwen/LoRA model.

The current implementation is a PyTorch decoder-only Transformer trained from
random initialization, with a byte-level tokenizer and starter configuration:

- Vocabulary: 259 tokens
- Context length: 128 tokens
- Hidden size: 128
- Attention heads: 4
- Transformer layers: 2

The Colab notebook's 300-step Python curriculum is a pipeline smoke test only.
It is not a capable coding or planning assistant. The private Dejavu export
path is an experiment for owner-specific training and must be evaluated before
any model is used to answer real planning questions.

## Training

Use the existing notebook and trainer in Bot.py. For a private Dejavu run,
set `USE_DEJAVU_DATA = True` in the Colab notebook and upload the JSON array
exported by the signed-in owner. The notebook invokes
`python -m model.dejavu_data` and passes the generated JSONL files to the
existing `model.train` pipeline.

Keep checkpoints in private Google Drive. Do not commit the export, corpus,
checkpoint or generated model files to GitHub.

## Promotion gates

1. Verify the notebook tests and model tests pass.
2. Confirm the dataset manifest, source, consent and owner scope.
3. Keep plan-level held-out examples separate from training.
4. Measure train and validation loss and run task-level tests for arithmetic,
   plan summaries, English and Kiswahili instructions.
5. Test memorization and private-data leakage.
6. Do not deploy until quality is materially better than the untrained
   baseline and the inference service has authentication and isolation.
