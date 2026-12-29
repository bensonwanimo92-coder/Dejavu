# Ask Benson baseline model decision

## Initial baseline

- Model: `Qwen/Qwen3-0.6B`
- Model card: https://huggingface.co/Qwen/Qwen3-0.6B
- Declared model licence: Apache-2.0 (verify the model card and licence file again at download time).
- Size: 0.6B parameters.
- Reported language coverage: 100+ languages.
- Why this candidate: small enough to be a practical first benchmark on rented/free GPU for LoRA experiments, with a multilingual starting point relevant to English and Kiswahili use.

This is a **baseline to benchmark**, not a claim that a 0.6B model is already highly capable. Compare it against at least one African-language-focused candidate on a fixed Ask Benson test set before promoting it. Keep the base-model revision, licence text, tokenizer, and hashes in the training manifest.

## Training command

After a clean consented dataset has been prepared:

```bash
python ai/train_lora.py \
  --model Qwen/Qwen3-0.6B \
  --data-dir data/processed \
  --output-dir runs/ask-benson-qwen3-0.6b-v1 \
  --target-modules q_proj,k_proj,v_proj,o_proj \
  --qlora --resume
```

Run this on a CUDA GPU. Do not attempt QLoRA on the 16 GB integrated-GPU laptop; it is a poor fit for 4-bit CUDA training. Use the laptop for data preparation, tests and small CPU inference benchmarks, and use a GPU runtime for adapter training.

## Model acceptance gates

1. Validate the licence and exact model revision.
2. Run the test suite for English, Kiswahili, plot arithmetic, budgets, planning, tool-use and refusal/privacy cases.
3. Compare base versus adapter; reject an adapter if it regresses general quality or memorizes private data.
4. Benchmark cold start, warm time-to-first-token, tokens/second, peak RAM/VRAM and p50/p95 latency.
5. Keep the previous adapter and checkpoint until the candidate passes all gates.
