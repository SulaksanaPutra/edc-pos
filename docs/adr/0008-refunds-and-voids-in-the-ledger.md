# ADR-0008: Refunds and Voids in the Ledger

- **Status:** Accepted
- **Date:** 2027-01-01

## Context

The ledger engine could build refund and void batches, but nothing saved them. `applyRefundWithOcc` accepted any balanced rows from its caller, so an order and its ledger could disagree. Nothing could save a void.

## Decision

- **The database method builds the ledger rows.** `applyRefundWithOcc` and `applyVoidWithOcc` read the order's rows, build the batch with `OrderReversalJournal`, and save the order, the `RefundRecord`, and the ledger rows in one transaction. Callers cannot pass their own rows.
- **Amounts and accounts come from the order's own ledger rows**, not from the payment type. A wallet payment that was held first is in `1030-WALLET_ESCROW`, and a reseller part payment is in `2030-CUSTOMER_DEPOSITS`.
- **A void mirrors every row of the order**, moves its payments to `REVERSED`, and needs an open batch.
- **A refund returns its share of the tax.** The share is the tax due on everything refunded so far, minus the tax already returned, so the parts always add up to the full tax. The last refund also returns the cash rounding. The card fee is not returned.
- **Used booking credit goes back to `2030-CUSTOMER_DEPOSITS`.** A void returns it with the payments. Refunds return the payments first, then the credit.
- **`refundableRemainingMinor` starts as `totalMinor + depositPaidMinor`**, so credit can be refunded.
- **A request that is sent again posts nothing.** It is recognized by its `idempotencyKey`. The same key with another amount, payment, or order is refused.
- **Ledger rows are read in the order they were saved.** Sorting by time and ID broke the hash chain when rows had the same time.

Schema version 7 makes `payment_leg_id` and `gateway_refund_ref` optional in `refund_records`.

## Limits

- No screen calls these methods yet. The void and refund button in Transaction Details only closes the drawer.
- The backend has no call to release a claimed booking, so a returned credit is only in the local ledger.
- `applyRefundWithOcc` does not check that the batch is settled. Callers must use `RefundVoidGuard.validateRefund` first.
