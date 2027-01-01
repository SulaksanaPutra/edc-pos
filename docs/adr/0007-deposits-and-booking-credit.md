# ADR-0007: Deposits and Booking Credit

- **Status:** Accepted
- **Date:** 2027-01-01

## Context

A customer can pay before the visit, as a deposit or as a seat with a minimum spend. The register subtracted that money from the bill but did not save it. The order did not record it, and the ledger had no line for it. A booking that was already paid in full could not be used at all. Single payments also recorded no tax.

## Decision

- **Every sale records its tax.** Single payments now use the same ledger engine and hash chain as split payments.
- **Money paid in advance has its own account**, `2030-CUSTOMER_DEPOSITS`. A reseller part payment adds to it. Tax is recorded at the visit, with the full bill.
- **The order saves what was used** in `orders.deposit_paid_minor`. Using it moves that amount from `2030` to `4010-GROSS_SALES`.
- **A booking can carry credit.** The backend sends `creditMinor` on a paid booking. Adding it to a bill adds no lines. The credit covers the bill after tax.
- **A bill with nothing left to pay closes without a payment.** The order is saved first, then the booking is claimed from the backend, then the ledger is written. If the claim fails, the order is cancelled and the bill stays open. Ledger rows for such a bill have no payment, so `ledger_entries.payment_leg_id` is optional.
- **Cash rounding moves between sales and `5020-ROUNDING_ADJ`.** The cash amount already includes the rounding, so posting it to `1010-CASH` counted it twice.

Schema version 6 adds the column, rebuilds `ledger_entries`, and keeps the existing rows.

## Limits

- Credit is used once. What is left when the bill closes is not returned. Credit that was used comes back when the bill is voided or fully refunded (`ADR-0008`). This is an assumption to confirm with a real venue.
- Credit covers tax and service too. This is also an assumption.
- When a bill with credit also has a payment, the booking is claimed after the payment. If that call fails, the backend still shows the credit as unused.

## Alternative Not Chosen

Treating credit as a payment type. It would appear in End of Day payment totals, although no money arrives that day.
