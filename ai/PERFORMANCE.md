# Ask Benson — response-time engineering

## Latency tiers

Do not route every request through generative inference.

| Request class | Preferred path | Target |
|---|---|---|
| Navigation, settings, saved totals | Local/UI or cached deterministic result | Usually milliseconds |
| Plot area, budget arithmetic, unit conversion | Deterministic calculator | Usually milliseconds |
| Read a user's saved plan | Owner-scoped indexed Firestore query with a short-lived cache | Network-dependent |
| Explain, compare or design a plan | Warm owned-model inference with streaming | Benchmark and optimize; not guaranteed milliseconds |
| Generate a house layout | Constraint/geometry engine plus model-assisted requirements | Depends on complexity |

## Serving optimizations

1. Keep one model worker warm; do not load weights for every request.
2. Start with a small, licence-verified model and a LoRA adapter. Use 4-bit weight quantization on supported GPU hardware; benchmark quality loss.
3. Use a fast tokenizer, bounded context windows and a compact system prompt.
4. Retrieve only relevant records for the authenticated owner. Cache by owner ID + record version; invalidate on Firestore updates.
5. Cache deterministic outputs (area, totals, unit conversions) separately from model-generated answers.
6. Stream output as soon as the first token is ready. Track time-to-first-token, total latency, tokens/second, memory and error rate.
7. Batch concurrent requests where the serving engine supports it; avoid batching a single interactive request behind a large queue.
8. Evaluate prefix/KV caching and speculative decoding only after measuring the real bottleneck.
9. Keep the model process and app-data retrieval service in the same nearby region where practical; avoid serial network round trips.
10. Apply request timeouts, token limits, rate limits and graceful fallback to deterministic tools.

## Privacy and cache safety

- Cache keys must include the authenticated UID and data version. Never share cached private context across users.
- Do not cache raw secrets or private records in a shared/global cache.
- Do not log prompts containing personal data by default.
- A model answer based on a user's live records must identify the records/time used when that improves trust.
- Training data is not the serving cache. Revoking training consent prevents future exports; it does not automatically erase an already trained checkpoint, so keep dataset lineage and a model replacement/deletion process.

## Benchmarks before promotion

Measure on the actual deployment hardware using representative English and Swahili prompts:
- warm and cold start latency;
- p50/p95 time-to-first-token;
- p50/p95 total response time;
- tokens per second;
- peak RAM/VRAM;
- factual/planning accuracy and calculation correctness;
- cross-user privacy isolation.

Do not advertise "millisecond AI" unless measured results support that exact claim. The practical goal is millisecond deterministic operations and the fastest feasible streaming generation for reasoning.
