#!/usr/bin/env python3
"""Reproducible LoRA/QLoRA supervised fine-tuning for Ask Benson.

The base model is deliberately configurable: verify its licence and hardware fit
before use. Training examples must already have explicit consent and be cleaned
by prepare_dataset.py.
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path

import torch
from datasets import load_dataset
from peft import LoraConfig, get_peft_model, prepare_model_for_kbit_training
from transformers import (
    AutoModelForCausalLM,
    AutoTokenizer,
    DataCollatorForLanguageModeling,
    Trainer,
    TrainingArguments,
)


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--model", required=True, help="Verified open-weight model ID or local path")
    parser.add_argument("--data-dir", type=Path, required=True)
    parser.add_argument("--output-dir", type=Path, required=True)
    parser.add_argument("--epochs", type=float, default=2.0)
    parser.add_argument("--max-length", type=int, default=1024)
    parser.add_argument("--batch-size", type=int, default=1)
    parser.add_argument("--gradient-accumulation", type=int, default=8)
    parser.add_argument("--learning-rate", type=float, default=2e-4)
    parser.add_argument("--resume", action="store_true")
    parser.add_argument("--target-modules", default="q_proj,k_proj,v_proj,o_proj", help="Comma-separated module names for the selected model family")
    parser.add_argument("--qlora", action="store_true", help="Use 4-bit quantization when CUDA is available")
    args = parser.parse_args()

    train_file = args.data_dir / "train.jsonl"
    valid_file = args.data_dir / "validation.jsonl"
    if not train_file.is_file() or not valid_file.is_file():
        raise SystemExit("Expected train.jsonl and validation.jsonl in --data-dir")
    if args.max_length < 128 or args.batch_size < 1 or args.gradient_accumulation < 1:
        raise SystemExit("Invalid sequence length or batch settings")

    tokenizer = AutoTokenizer.from_pretrained(args.model, use_fast=True)
    if tokenizer.pad_token is None:
        tokenizer.pad_token = tokenizer.eos_token

    model_kwargs = {"low_cpu_mem_usage": True}
    if args.qlora:
        if not torch.cuda.is_available():
            raise SystemExit("QLoRA requires a CUDA GPU; use a GPU runtime or omit --qlora")
        from transformers import BitsAndBytesConfig
        model_kwargs.update({
            "quantization_config": BitsAndBytesConfig(
                load_in_4bit=True,
                bnb_4bit_quant_type="nf4",
                bnb_4bit_compute_dtype=torch.bfloat16 if torch.cuda.is_bf16_supported() else torch.float16,
                bnb_4bit_use_double_quant=True,
            ),
            "device_map": "auto",
        })
    model = AutoModelForCausalLM.from_pretrained(args.model, **model_kwargs)
    if args.qlora:
        model = prepare_model_for_kbit_training(model)
    model.config.use_cache = False

    targets = [name.strip() for name in args.target_modules.split(",") if name.strip()]
    if not targets:
        raise SystemExit("At least one LoRA target module is required.")
    lora = LoraConfig(
        r=16, lora_alpha=32, lora_dropout=0.05,
        bias="none", task_type="CAUSAL_LM", target_modules=targets,
    )
    model = get_peft_model(model, lora)

    dataset = load_dataset(
        "json",
        data_files={"train": str(train_file), "validation": str(valid_file)},
    )

    def format_and_tokenize(row):
        prompt = (
            "### Instruction:\\n" + row["instruction"].strip()
            + ("\\n\\n### Context:\\n" + row["input"].strip() if row.get("input", "").strip() else "")
            + "\\n\\n### Response:\\n" + row["output"].strip()
            + tokenizer.eos_token
        )
        return tokenizer(prompt, truncation=True, max_length=args.max_length)

    tokenized = dataset.map(format_and_tokenize, remove_columns=dataset["train"].column_names)
    args.output_dir.mkdir(parents=True, exist_ok=True)
    training = TrainingArguments(
        output_dir=str(args.output_dir),
        num_train_epochs=args.epochs,
        per_device_train_batch_size=args.batch_size,
        per_device_eval_batch_size=1,
        gradient_accumulation_steps=args.gradient_accumulation,
        learning_rate=args.learning_rate,
        warmup_ratio=0.03,
        lr_scheduler_type="cosine",
        logging_steps=10,
        eval_strategy="steps",
        eval_steps=50,
        save_strategy="steps",
        save_steps=50,
        save_total_limit=3,
        load_best_model_at_end=True,
        metric_for_best_model="eval_loss",
        greater_is_better=False,
        fp16=torch.cuda.is_available() and not torch.cuda.is_bf16_supported(),
        bf16=torch.cuda.is_available() and torch.cuda.is_bf16_supported(),
        gradient_checkpointing=True,
        optim="adamw_torch",
        report_to="none",
        seed=42,
    )
    trainer = Trainer(
        model=model,
        args=training,
        train_dataset=tokenized["train"],
        eval_dataset=tokenized["validation"],
        data_collator=DataCollatorForLanguageModeling(tokenizer=tokenizer, mlm=False),
    )
    resume_checkpoint = None
    if args.resume:
        checkpoints = sorted(
            args.output_dir.glob("checkpoint-*"),
            key=lambda p: int(p.name.split("-")[-1]),
        )
        if checkpoints:
            resume_checkpoint = str(checkpoints[-1])
    result = trainer.train(resume_from_checkpoint=resume_checkpoint)
    trainer.save_model(str(args.output_dir / "adapter"))
    tokenizer.save_pretrained(str(args.output_dir / "adapter"))
    trainer.save_state()
    manifest = {
        "base_model": args.model,
        "adapter_type": "LoRA",
        "target_modules": targets,
        "quantized_4bit": args.qlora,
        "train_examples": len(tokenized["train"]),
        "validation_examples": len(tokenized["validation"]),
        "max_length": args.max_length,
        "epochs": args.epochs,
        "global_step": trainer.state.global_step,
        "train_loss": result.metrics.get("train_loss"),
        "eval_metrics": trainer.evaluate(),
        "resume_checkpoint": resume_checkpoint,
        "note": "Keep the dataset manifest and model licence alongside this output.",
    }
    (args.output_dir / "training_manifest.json").write_text(
        json.dumps(manifest, indent=2), encoding="utf-8"
    )
    print(json.dumps(manifest, indent=2))


if __name__ == "__main__":
    main()
