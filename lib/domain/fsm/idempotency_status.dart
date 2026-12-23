/// Outcome status of an idempotency key and debounce evaluation.
enum IdempotencyStatus { allowed, coalesced, invalidKey, duplicateKey }
