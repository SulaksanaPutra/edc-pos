# POS — Ubiquitous Language Glossary

This glossary defines the canonical domain, accounting, hardware, and resilience terminology used across POS documentation, architecture, tests, and code.

---

## Core Commerce & Shift Terms

- **Active Shift (`ShiftSession`)**: A single traceable cash-drawer and transaction custody period on a terminal, opened by an authenticated operator with a recorded opening float and closed via 3-way End-of-Day (EOD) reconciliation. Only one shift may be `OPEN` per terminal at any time.
- **Cashier / Operator**: A provisioned branch staff member stored in the local terminal directory with a role (`staff`, `supervisor`, `guest`, `reseller`) and a salted hash of their 6-digit PIN.
- **Reseller (Affiliate)**: A person outside the store who sells its bookings for a commission. A reseller signs in online with a reseller code and PIN, never opens a shift, and never appears in the cashier list. Their orders carry a `resellerId` instead of a `shiftId`. A tenant switches this off with `allowResellerSales: false`.
- **Cash Rounding**: Rounding applied only when a checkout includes a Cash tender leg. The cash payable is rounded half-to-even to the store's `cashRoundingStep` (e.g. `Rp 50`, `$0.05`), and the exact delta is booked to `5020-ROUNDING_ADJ` so double-entry totals remain conserved. Non-cash orders carry no cash rounding.
- **Held Order**: A persisted `DRAFT` cart parked by an operator with an optional cashier note. Held orders survive terminal lock and cashier handover, and must be either resumed to completion or explicitly discarded before the active shift can be closed.
- **Kala Roastery Seed Catalog**: The locally seeded Drift product catalog, terminal configuration (`storeName`, `registerLabel`, `terminalId`), and demo staff roster used by the self-contained client runtime.
- **Opening Float**: The physical cash balance verified in the register drawer when opening a shift (int64 minor units).
- **Order (`Order`)**: A customer basket snapshot (`OrderStatus`) containing line items, optional order-level discount (`None` or `Member 10%`), store tax, internal MDR estimate, cash rounding adjustment, refundable remaining balance, and optimistic concurrency `version`.
- **Store Tax (`TaxRule`)**: Tax label and rate in basis points sent by the backend (e.g. VAT at `1100`, labelled `PPN` in Indonesian stores), applied over `netTaxable = subtotal - orderDiscount` with integer Banker's Rounding (round-half-to-even). Each order keeps the rule it was priced with.
- **Session Context**: The single runtime source of truth for active terminal identity (`terminalId`, `storeName`, `registerLabel`), active shift ID, and active authenticated operator, consumed uniformly across Screens 01–06.

---

## Payment Execution, FSM & Accounting Terms

- **Banker's Rounding (Round-Half-to-Even)**: Deterministic integer rounding rule used for basis-point tax/MDR calculations (`(amount * bps) / 10000`) where exact `.5` midpoints round to the nearest even integer, eliminating systematic upward rounding bias.
- **Batch (`SettlementBatch`)**: The grouping of unsettled electronic transactions on a terminal/acquirer prior to End-of-Day batch settlement. `batch_status == OPEN` permits zero-fee **Void**; `batch_status == SETTLED` requires a **Refund**.
- **Booking Credit (`creditMinor`)**: Money a guest paid before the visit that can be spent on the bill, such as a seat with a minimum spend. It adds no line item, covers the bill after tax, and is used once (`ADR-0007`).
- **Chart of Accounts (CoA)**: The canonical numeric+semantic account registry enforced across all `LedgerEntry` rows:
  - `1010-CASH` — Physical register cash drawer
  - `1020-MERCHANT_CLEARING` — Acquirer / gateway receivable clearing account
  - `1030-WALLET_ESCROW` — Customer loyalty / store-wallet escrow balance
  - `2010-TAX_PAYABLE` — Accrued tax liability
  - `2020-UNSETTLED_HOLD` — Pending split-tender reservation liability
  - `2030-CUSTOMER_DEPOSITS` — Money customers paid before their visit
  - `4010-GROSS_SALES` — Recognized net sales revenue
  - `5010-MDR_EXPENSE` — Internal Merchant Discount Rate / gateway interchange fee (merchant-borne; zero customer surcharge)
  - `5020-ROUNDING_ADJ` — Cash rounding adjustment gain/loss (cash rounding)
- **Compensating Saga**: The automated rollback sequence executed when a subsequent leg in a split-tender checkout fails or exhausts retries, releasing (`RELEASE_HOLD`) or reversing all previously held/captured legs before returning control to the cart.
- **Double-Entry Micro-Ledger**: The append-only `LedgerEntries` table in encrypted SQLite where every financial mutation writes balanced debit and credit rows obeying `SUM(debitMinor) == SUM(creditMinor)` with zero mutable balance columns.
- **Dynamic QRIS**: A single-order, exact-amount Indonesian Quick Response Code Standard payment intent with a `5-minute` monotonic TTL and a `60-second` post-expiry late-webhook grace listener.
- **Idempotency Key (`UUIDv7`)**: A time-ordered, globally unique 128-bit identifier persisted to the local WAL before any external I/O and attached to every mutating gateway or EDC call to prevent duplicate charges across double-taps, retries, or crash recoveries.
- **Largest Remainder Method (Hare-Niemeyer)**: Integer allocation algorithm used to split amounts or taxes across multiple legs/seats so that `SUM(parts) == totalMinor` with zero lost minor units.
- **Merchant Discount Rate (MDR)**: The interchange/processing fee assessed on electronic payment rails, tracked internally via `5010-MDR_EXPENSE` with no surcharge passed to the customer.
- **Minor Unit (`Money`)**: Signed 64-bit integer in the smallest unit of a `Currency` (`Rp 1 = 1`, `$1.00 = 100`). `Money` always carries its currency and rejects mixing two currencies. Floating-point types (`double`, `num`) are prohibited.
- **Store Money Settings (`StoreMoneySettings`)**: Currency, tax, cash rounding step, cash suggestions, custom amount presets, and offline limits. Sent by the backend in `/v1/terminal/config`, cached in SQLite, and required before any sale.
- **Monotonic FSM (`PaymentLegState`)**: Forward-only 10-state payment leg lifecycle governed by strictly increasing rank (`0..100`) and strictly increasing `serverEventSeq`, rejecting regressive or out-of-order updates (such as a delayed `PENDING` webhook arriving after `PAID`).
- **Optimistic Concurrency Control (OCC)**: Version-checked mutation guard (`WHERE version = :expectedVersion`) preventing concurrent double-spends on wallet balances and concurrent over-refunds on `refundableRemainingMinor`.
- **Payment Leg (`PaymentLeg`)**: A single tender execution within an Order (e.g., Leg 1 Loyalty Wallet Hold + Leg 2 EDC Card Capture). Single-tender orders have exactly one leg; split-tender orders have two or more legs whose amounts sum exactly to the order payable total.
- **Refund (`RefundRecord`)**: An append-only full or partial credit reversal against a `SETTLED` transaction, strictly bounded by `0 < refundAmount <= refundableRemainingMinor` and gated by Supervisor PIN + structured Reason Code.
- **Single-Flight Lock**: An execution and navigation guard (plus `750ms` tap debounce) ensuring that once a payment intent is locked and written to the WAL, redundant taps join the existing in-flight future and back/cancel navigation is blocked during critical hardware phases (`READING_CHIP`, `AUTHORIZING`).
- **Void**: A pre-settlement cancellation of a `PAID` leg while `batch_status == OPEN`, transitioning `PAID -> REVERSED` with balanced offsetting ledger entries and zero interchange fee penalty.

---

## Hardware, Resilience & Security Terms

- **3-Way EOD Reconciliation**: End-of-Day per-rail cross-check comparing **Local Register (WAL)** totals against **EDC Terminal Batch** totals (Card rail) and **Acquirer Settlement** totals (Card & QRIS/E-Wallet rails), alongside physical **Cash Drawer Count** verification.
- **Boot Recovery**: Cold-start WAL scan executed before shift entry that detects any non-terminal `IN_FLIGHT`, `UNKNOWN_TIMEOUT`, or `COMPENSATING` payment legs, queries gateway/EDC status, auto-reverses or confirms them, and gates register unlock (with Supervisor Exception Bypass unlocking only after a `15-second` network inquiry timeout).
- **Chaos Console (Staging-Only)**: Screen 06 (`06A` Fault Injector + `06B` Double-Entry Ledger Live Viewer), compiled exclusively into `lib/main_staging.dart` (`--dart-define=ENABLE_CHAOS=true`) and 100% tree-shaken out of `lib/main_production.dart`.
- **Dual Clock (`DualClock`)**: Paired time source providing `serverSyncedMs` (RFC 7231 / NTP offset-corrected UTC epoch for audit timestamps) and `monotonicMs` (non-decreasing elapsed uptime immune to OS clock manipulation, mandatory for all TTLs, lockouts, and expiries).
- **Exception Event (`ExceptionEvent`)**: An actionable anomaly surfaced in Supervisor Console Tab 1 (`lateQris`, `pendingAutoReversal`, `declinedOfflineReplay`, `stuckCompensation`, `eodMismatch`) that hard-blocks shift closure until resolved by a supervisor.
- **Hardware Abstraction Layer (HAL)**: Pure-Dart Hexagonal port boundary (`EdcDriverPort`, `ReceiptPrinterPort`) decoupling the domain core from concrete vendor SDKs (PAX/Sunmi AIDL, BLE/TCP ECR, ESC/POS) and staging simulators.
- **Offline Store-and-Forward Queue (`OfflineQueue`)**: Encrypted local FIFO replay queue for offline-eligible transactions (Cash and offline-queued EDC Card only), hard-capped at `10` transactions, the store's cumulative exposure and per-ticket limits, `4-hour` monotonic TTL, and `2` offline attempts/hour per masked card.
- **PAN Masking (`PanMasker`)**: Mandatory redaction pipeline ensuring primary account numbers never appear unmasked in logs, telemetry, or database records (`BIN******LAST4` / `•••• 1234`), and CVV/PIN/Track-2 data are stripped prior to serialization.
- **Printer Decoupling**: Architectural invariant guaranteeing that post-approval thermal printer faults (`PAPER_OUT`, `LID_OPEN`, `LOW_BATTERY`, `BLUETOOTH_TIMEOUT`) never void or block an approved sale; `Start New Sale` stays enabled and reprints carry a `*** DUPLICATE COPY / REPRINT ***` header based on WAL-persisted `printCount`.
- **Process Lifecycle Port (`ProcessLifecyclePort`)**: Hexagonal port abstracting hard process termination for the `Kill App Before EDC Ack` chaos fault — invokes real process exit in interactive staging runs and a deterministic simulated cold-restart back to Boot Recovery in widget/integration tests.
- **Structured Reason Code**: Mandatory auditable enum (`DEFECTIVE_PRODUCT`, `CUSTOMER_CANCELLATION`, `DUPLICATE_CHARGE`, `FRAUD_DISPUTE`, `EOD_VARIANCE_APPROVED`, `BOOT_RECOVERY_DEFERRED`) required alongside Supervisor PIN on every privileged mutation.
- **Supervisor Override QR**: A one-time signed emergency unlock payload scanned on Screen `01D` to clear a terminal `Hard Lockdown` after 8 consecutive failed PIN attempts.
- **WAL-Before-I/O**: Non-negotiable durability invariant requiring every `Order` and `PaymentLeg(INITIATED)` to commit to SQLCipher WAL (`PRAGMA journal_mode = WAL`, `PRAGMA synchronous = FULL`) *before* any external EDC or network call is dispatched.

---

## App Language Terms (English and Indonesian)

The app starts in English. Staff can set the terminal to Indonesian. A guest's choice ends with their session.

Write Indonesian the way local cashiers and shoppers speak. Keep the English term when it is the everyday word, and keep it when unsure. Use each term the same way on every screen and receipt. Identical English and Indonesian text is not a missing translation.

**Kept in English:** Checkout, Scan, Barcode, Voucher, Item, Refund, Void, Shift, Supervisor, Printer, Online, Offline, Split Payment, PIN, SKU, QRIS, EDC, Virtual Account, Subtotal, Total.

| English | Indonesian in the app |
|---|---|
| Pay / Payment | Bayar / Pembayaran |
| Cash | Tunai |
| Change | Kembalian |
| Receipt | Struk |
| Tax | Pajak |
| Cancel | Batal |
| Try again | Coba lagi |
| Search | Cari |
| Cashier | Kasir |
| Held Orders | Order Hold |
| Card terminal | Terminal kartu |
