/// Callback generating deterministic entry IDs within a journal batch.
typedef LedgerEntryIdFactory =
    String Function({required String journalBatchId, required int lineIndex});
