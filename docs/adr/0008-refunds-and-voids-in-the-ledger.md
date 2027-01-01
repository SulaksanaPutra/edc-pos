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

- **Money is returned before the sale is saved.** `OrderReversalRunner` asks the bank to return QRIS and virtual account payments. For a card, the supervisor voids or refunds it on the terminal and types its reference number. Cash is handed back after the save.
- **A bank request is saved before it is sent**, as an open `pendingAutoReversal` exception. `commitReversalRequest` refuses it if the order changed, so the bank is not asked. With no clear answer it stays open, blocks closing the shift, and is sent again with the same key, so the customer is not paid twice.
- **Closing the shift moves its `PAID` payments to `SETTLED`**, in the same transaction. Before this, no sale could pass `RefundVoidGuard.validateRefund`.
- **Refunds count in the End of Day totals of the shift that pays them**, not the shift that made the sale.

Schema version 7 makes `payment_leg_id` and `gateway_refund_ref` optional in `refund_records`.

## Limits

- The app cannot check a typed card reference number with the terminal.
- The backend has no call to release a claimed booking, so a returned credit is only in the local ledger.
- `applyRefundWithOcc` does not check that the batch is settled. `OrderReversalRunner` checks it with `RefundVoidGuard.validateRefund` first.
