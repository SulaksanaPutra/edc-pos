# ADR-0003: Integer Financial Math, Unified Double-Entry Ledger & EOD 3-Way Reconciliation

- **Status:** Accepted
- **Date:** 2026-12-23

## Context

Across `docs/specs/00`, `02`, `04`, `05`, `06`, `07` and Stitch prototypes `02C`, `04C`, `05D`, `06B`, several financial specifications contradicted each other:
- Tax & surcharges varied between `11% service + 10% VAT` (`Spec 00`), `PPN 11%` + `Cash Rounding (50)` (`pos_register_3`), and customer-borne MDR + line-level discounts (`Spec 02`).
- Offline caps varied between `$1,000 global / $50 ticket` (`Spec 00`) and `10 txns / Rp 2.000.000` (`Spec 04`, `pos_register_16`).
- Three incompatible Chart of Accounts naming schemes existed across `Specs 05, 06, 07`.
- Stitch `pos_register_19` (`05D`) displayed identical 3-way totals across WAL, EDC Batch, and Acquirer even when Cash and QRIS orders were present, and allowed batch closure while 3 Exceptions remained open.

## Decision

1. **Store-Currency `int64` Pricing & Rounding Pipeline:**
   - All monetary values across domain, database, and UI use `int` (`int64` minor units) or `Money`, which carries its `Currency`. Zero `double`/`num` types in `lib/domain/**`.
   - Currency, tax, cash rounding, cash suggestions, and offline limits come from `moneySettings` in `/v1/terminal/config` and are cached in SQLite. They are never hardcoded (`FIN-12`).
   - Discounts are **order-level** (`None` or `Member 10%` at `1000 bps`).
   - Tax uses the store's **`TaxRule`** (label and basis points) computed on `netTaxable = subtotal - discount` using integer **Banker's Rounding** (round-half-to-even). No service charge is applied.
   - **MDR / Interchange Fee** is tracked internally as a merchant expense (`5010-MDR_EXPENSE`) with no customer surcharge.
   - **Cash Rounding (`cashRoundingStep`)** applies **only** when the checkout includes a Cash tender leg, rounding the cash payable to the nearest step (half-to-even) and posting the exact delta to `5020-ROUNDING_ADJ`. Non-cash tenders always have `cashRoundingMinor = 0`.
   - Multi-leg splits and pro-rata tax allocations use the **Hare-Niemeyer Largest Remainder Method** so `SUM(parts) == totalMinor`.

2. **Unified Numeric+Semantic Chart of Accounts:**
   - All `LedgerEntry` rows use one canonical account enum:
     - `1010-CASH`
     - `1020-MERCHANT_CLEARING`
     - `1030-WALLET_ESCROW`
     - `2010-TAX_PAYABLE`
     - `2020-UNSETTLED_HOLD`
     - `2030-CUSTOMER_DEPOSITS` (see `ADR-0007`)
     - `4010-GROSS_SALES`
     - `5010-MDR_EXPENSE`
     - `5020-ROUNDING_ADJ`
   - Every captured payment leg writes explicit balanced double-entry lines for gross capture, tax accrual, internal MDR expense (when `> 0`), and cash rounding adjustment (when `!= 0`), satisfying `SUM(debitMinor) == SUM(creditMinor)` per journal batch and across the entire ledger.

3. **Offline Store-and-Forward Risk Bounds:**
   - Only **Cash** and **offline-queued EDC Card** are permitted while offline; **QRIS**, **E-Wallet**, and **Loyalty Points** are hard-blocked offline.
   - Offline queue insertion hard-enforces: max `10` queued transactions, the store's cumulative exposure cap and per-ticket cap, `4-hour` monotonic TTL (`14,400,000 ms`), and max `2` offline attempts/hour per masked card hash.
   - Replays execute strictly FIFO using the original `idempotencyKey`; host declines quarantine into `declinedOnReplay` and generate an open `ExceptionEvent`.

4. **Per-Rail 3-Way EOD Reconciliation & Closure Gate (`05D`):**
   - EOD reconciliation compares totals **per rail**:
     - **Card (Visa/Mastercard/Debit):** `Local WAL` vs. `EDC Terminal Batch` vs. `Acquirer Settlement`.
     - **Dynamic QRIS / E-Wallet:** `Local WAL` vs. `Acquirer Settlement` (`EDC Batch = N/A`).
     - **Cash:** `Local WAL` vs. `Physical Counted Cash` (`EDC Batch = N/A`, `Acquirer = N/A`).
   - **Open Tab 1 Exceptions** (`openCount > 0`), **unresolved Held Orders**, and **payments without a confirmed result** strictly **hard-block** shift closure (no override).
   - Non-zero **rail or cash drawer variances** block closure unless authorized with **Supervisor PIN + `EOD_VARIANCE_APPROVED` Reason Code**.

## Consequences

- **Positive:** Eliminates all financial math ambiguities; enables property-based testing (`glados`) for `FIN-02` (Banker's Rounding) and `FIN-03` (zero-sum double-entry conservation across sales, splits, cash rounding, voids, refunds, and MDR).
- **Positive:** Fixes the accounting contradiction in Stitch `pos_register_19` so EOD totals are mathematically truthful across Cash, QRIS, and EDC rails.
- **Tradeoff:** Cash rounding introduces a signed adjustment line (`5020-ROUNDING_ADJ`) that must be included in Void/Refund mirror calculations when reversing a cash transaction.
