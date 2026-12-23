# 1. Screen Overview & Purpose

The Exception Desk, Void/Refund & End-of-Day (EOD) Reconciliation screen serves as the supervisor and finance-grade operations center within the AegisTill Flutter mPOS application. In field operations, discrepancies frequently arise from asynchronous payment webhooks (e.g., late dynamic QRIS payments), communication drops during card authorization, and edge-case splits. This module is engineered to eliminate midnight spreadsheet reconciliations, manual ledger corrections, and post-shift financial drift.

## Core Objectives

- **Eliminate Unaccounted Cash and Digital Drift:** Intercept and surface orphaned or delayed webhooks directly in-app, allowing real-time order binding or automated reversing.

- **Enforce Strict Void vs. Refund Transitions:** Ensure absolute determinism regarding card batch settlement status, eliminating gateway errors caused by issuing a void against a closed batch or a refund against an open terminal batch.

- **Mitigate Concurrency and Over-Refund Risks:** Enforce distributed locks and optimistic concurrency controls (refundable_remaining) to avoid double-refund exploits.

- **Automate 3-Way EOD Reconciliation:** Correlate local write-ahead transaction logs (WAL), physical EDC terminal batch registers, and upstream acquirer settlement clearing files prior to shift closure.

# 2. UI Elements & Layout

The screen is implemented as an elevated Flutter scaffold featuring a persistent system status header and a 3-tab layout wrapped in an authenticated state container.

+-----------------------------------------------------------------------+

\| \[\<-\] Back Exception Desk & Audit Console Batch \#402 \[OPEN\] \|

\|---\|+-----------------------------------------------------------------------+

\| \[Tab 1: Exceptions (3)\] \| \[Tab 2: History & Reversals\] \| \[Tab 3: EOD\] \|

+-----------------------------------------------------------------------+

## Tab 1: Exception Desk (Actionable Queue)

A scrollable, priority-ranked reactive card list backed by an event stream of anomalous transactions requiring administrative intervention.

### Exception Types

- **Unmatched Late QRIS Payments:** Inbound webhook received for a payment intent whose client session timed out or was marked abandoned.

- **Pending Auto-Reversals:** Timeout-reversal sequences that encountered network failure mid-handshake with the payment terminal.

- **Declined Offline Replays:** Store-and-forward SQLite offline transactions rejected by the host processor during back-online queue synchronization.

- **Stuck Split-Tender Compensations:** Multi-tender sessions where Tender A (e.g., Cash) was committed, but Tender B (e.g., EDC Card) dropped during auth, leaving an orphaned partial tender.

### Card Data Elements & Interactions

- **Timestamp & Latency:** Exact UTC receipt timestamp with latency delta (e.g., Settled +08.4s post-expiry).

- **Financial Metadata:** Transaction Amount (in operational currency), Settlement Gateway Reference ID, Acquirer Reference Number (RRN).

- **Correlation Status:** Associated Order ID (#1042), Terminal ID (TID-9082), and Operator ID.

- **Contextual Actions:**

  - Attach to Order \#XXXX: Triggers validation to verify the target order has not been resolved with alternate funds, subsequently reconciling the ledger.

  - Issue Auto-Refund: Immediately dispatches an automated credit reversal API payload to the source acquirer/wallet.

  - Force Void Split Tender: Marks the cash portion as refunded and cancels the draft order.

## Tab 2: Transaction History & Void/Refund Manager

An enterprise-grade transaction lookup table and reversal control terminal with strict parameter verification.

### Search & Filtering Header

- Unified search field supporting direct scanning or text input for:

  - Order ID (ORD-XXXXX)

  - Retrieval Reference Number (RRN)

  - Gateway Approval Code / Auth ID

  - Card Mask (Format: \*\*\*\* \*\*\*\* \*\*\*\* 1234)

- Filter chips: All, Unsettled Only, Settled, Partially Refunded, Voided.

### Transaction Detail Drawer

Opening a record slides out a modal bottom sheet displaying financial ledger details:

- **Settlement State Indicator:** Pill badge displaying either UNSETTLED_BATCH (Pre-cutoff, EDC batch open) or SETTLED (Post-cutoff, cleared with host).

- **Double-Entry Ledger Lines:** Breakdown of internal debit/credit assignments:

  - DR: 1010 - Merchant Checking Account

  - CR: 4010 - Gross Sales Revenue

  - DR: 5010 - Merchant Gateway Interchange Fee

- **Refund Availability Balance:** Explicit line item showing Original: \$140.00 \| Refunded: \$40.00 \| refundable_remaining: \$100.00.

- **Context-Aware Dynamic CTA:**

  - When batch_status == OPEN: Displays **"Void Transaction"**. Dispatches transaction reversal without acquiring merchant processing interchange penalties.

  - When batch_status == SETTLED: Displays **"Issue Refund"**. Invokes a partial or full merchant refund flow via upstream payment rails.

  - **System Guarantee:** Both CTAs will never appear concurrently.

- **Security Interlock:** Actioning either CTA triggers an authentication overlay requesting:

  - Supervisor Biometric prompt (LocalAuth) or 6-digit Supervisor PIN.

  - Mandatory Structured Reason Code dropdown (e.g., DEFECTIVE_PRODUCT, CUSTOMER_CANCELLATION, DUPLICATE_CHARGE, FRAUD_DISPUTE).

## Tab 3: EOD Batch & 3-Way Reconciliation

A side-by-side reconciliation matrix providing absolute clarity across internal and external financial ledgers.

| Field / Component | Local WAL Total (A) | EDC Terminal Batch (B) | Acquirer Settlement File (C) | Variance Flag |
|----|----|----|----|----|
| **Visa / Mastercard** | \$4,250.00 (42 tx) | \$4,250.00 (42 tx) | \$4,250.00 (42 tx) | MATCHED \[OK\] |
| **Dynamic QRIS** | \$1,820.50 (18 tx) | N/A (Cloud Routed) | \$1,780.50 (17 tx) | MISMATCH \[-\$40.00\] |
| **Cash in Drawer** | \$920.00 (15 tx) | N/A (Drawer Count) | N/A (Internal) | BALANCED |
| **Total Captured** | **\$6,990.50 (75 tx)** | **\$4,250.00 (42 tx)** | **\$6,030.50 (59 tx)** | **ACTION REQUIRED** |

### Discrepancy Highlighting & Controls

- Rows with a variance are highlighted in a subdued red hue, displaying an actionable diff badge (1 Unmatched Gateway Tx).

- Tapping a flagged line item opens an inline transaction differential list displaying the missing RRN, timestamp, and amount.

- **Sticky Primary Action Button:** "Close Batch & Export Audit Pack":

  - Enabled only when variance is zero OR when an override reason code is signed off by a supervisor.

  - Compiles an encrypted audit pack containing the WAL cryptographic hash, EDC settlement confirmation slip, and Acquirer reconciliation logs.

# 3. User Journey & Interaction Flow

## Step 1: Resolving a Late QRIS Payment Exception

\[Notification: Exception Badge\]

│

▼

\[Open Tab 1: Exception Desk\]

│

▼

\[Inspect Card: Late QRIS Payment\]

\- Landed +08.4s after terminal timeout

\- Amount: \$42.00 \| RRN: 902834891823

│

├───────────────────────────────────────────┐

▼ ▼

Customer Has NOT Paid Again Customer Already Paid (e.g. Card)

│ │

▼ ▼

Tap \[Attach to Order \#1042\] Tap \[Issue Auto-Refund\]

│ │

▼ ▼

System verifies Order \#1042 System generates refund payload;

is UNPAID; attaches webhook; dispatches to Gateway; updates

marks Order as COMPLETED. Exception Status to RESOLVED.

## Step 2: Processing an In-Store Sale Reversal

\[Open Tab 2: History & Reversals\]

│

▼

\[Input RRN / Scan Receipt Barcode\]

│

▼

\[Open Transaction Detail Drawer\]

│

▼

\[App Queries Local DB & Acquirer Batch State\]

│

├───────────────────────────────────────────┐

▼ ▼

\`batch_status == OPEN\` \`batch_status == SETTLED\`

│ │

▼ ▼

Render \[Void Transaction\] Render \[Issue Refund\]

│ │

▼ ▼

Prompt Supervisor PIN/Auth Prompt Supervisor PIN/Auth

│ │

▼ ▼

Select Reversal Reason Enter Amount (\<= refundable_remaining)

│ │

▼ ▼

Dispatch Void to EDC Terminal Acquire Idempotency Lock -\> Post Refund

│ │

▼ ▼

Zero out balance in WAL Append Partial/Full Refund Leg to WAL

## Step 3: Shift Closure & 3-Way EOD Diff

1.  The supervisor switches to Tab 3 at shift close.

2.  The mPOS client triggers a background sync:

    - Aggregates local Write-Ahead Logs (SQLite).

    - Polls connected Bluetooth/Network EDC Terminals via API for an active batch total (POS_TERMINAL_REPORT).

    - Pings the Acquirer Clearing Endpoint for real-time settlement totals.

3.  If a discrepancy exists (e.g., Late QRIS not resolved or an EDC drop), the interface highlights the mismatched line item.

4.  The supervisor resolves the discrepancy (e.g., by cross-referencing Tab 1 or executing a terminal re-query).

5.  Once the diff reflects zero variance, the supervisor taps "Close Batch & Export Audit Pack". The terminal executes an EDC BATCH_CLOSE sequence, locks local mutations, and transmits the signed audit pack to the cloud management console.

# 4. Edge Cases & Safeguards

## Late QRIS/QR Settlement Capture

- **Symptom:** The customer’s banking app debits funds, but due to cellular latency, the acquirer webhook hits the AegisTill ingestion gateway after the local POS timeout has expired and marked the order canceled.

- **Safeguard:** The webhook is written to the persistent unmatched_payment_events table and pushed to Tab 1 via a reactive WebSocket channel. The supervisor can resolve the balance directly from the UI without manual database interventions.

## Void vs. Refund Cutoff & Over-Refund Race Condition

- **Batch Cutoff Interlock:** A Void command nullifies an authorization before clearing. A Refund moves settled money. Void is strictly gated to batch_status == OPEN. The moment the EDC settlement sequence executes, the UI dynamically changes the action to Refund.

- **Concurrency Lock on Multi-Terminal:** If two supervisors attempt to refund the same transaction simultaneously from different mobile terminals:

  - The server uses optimistic concurrency with a monotonic version_id and strict validation on refundable_remaining:

UPDATE transaction_ledger

SET refundable_remaining = refundable_remaining - :refund_amount,

version_id = version_id + 1

WHERE transaction_id = :id

AND refundable_remaining \>= :refund_amount

AND version_id = :expected_version;



- If the record update affects 0 rows, the second transaction is rejected with an ERR_CONCURRENT_REFUND_ATTEMPT notification.

- Every refund request requires a UUIDv4 idempotency_key derived from order_id + refund_index + amount.

## End-of-Day Batch Discrepancy Isolation

- **Symptom:** Total terminal gross sales show a delta relative to local SQLite records.

- **Safeguard:** The application does not simply display raw total variances. The reconciliation engine runs an asymmetric outer join between the local WAL and the terminal batch journal indexed by RRN / Approval_Code. It flags the individual transactions that are missing, duplicated, or misreported.

## PIN Brute Force & Velocity Monitoring (Repeat-Card Refunds)

- **Supervisor PIN Throttling:** Failed PIN entries are rate-limited on-device (5 attempts initiate a 15-minute biometric lockout requiring Master Admin unlocking via the cloud console).

- **Tokenized PAN Velocity Tracking:** Tracks refund operations against the cryptographic card token (card_token generated via PCI-compliant terminal tokenization).

- **Velocity Rule:** Attempting more than 2 refunds to the same card hash within a rolling 60-minute window raises an ERR_VELOCITY_SUSPICION warning, requiring secondary biometric sign-off to prevent card-testing attacks and internal fraud.

## Account Freeze / Mid-Flight KYC Downgrade

- **Symptom:** The merchant’s processing tier is placed on a temporary compliance hold during a trading shift.

- **Safeguard:** The application distinguishes outbound capture capabilities from inbound reversal permissions. Under an ACCOUNT_RESTRICTED status, outbound sale authorizations are blocked, but Tab 1 and Tab 2 reversal paths remain fully operational to enable settlement of customer returns and clearance of orphaned funds.

# 5. Limitations & Tradeoffs

- **Operational Friction vs. Internal Fraud Mitigation:**

  - *Tradeoff:* Requiring supervisor authentication, biometric elevation, and structured reason codes for every void or refund introduces operational overhead at the counter.

  - *Rationale:* This friction is an intentional security control designed to prevent internal skimming, unauthorized reversals, and collusion.

- **Third-Party Acquirer Integration Dependencies:**

  - *Limitation:* True real-time 3-way reconciliation requires acquirers or aggregators to expose an instantaneous balance/clearing API.

  - *Fallback Strategy:* For legacy acquirers lacking real-time clearing APIs (delivering settlement files via batch CSV at T+1), the Acquirer column defaults to an asynchronous pending state (AWAITING_T1_CLEARING). Tab 3 supports a manual or scheduled SFTP settlement file import to finalize the 3-way match.

- **Integrity Constraints on Dynamic QRIS Order Binding:**

  - *Tradeoff:* Permitting supervisors to manually "Attach to Order" for late QRIS receipts carries the risk of binding an orphan payment to an order already settled via cash or card.

  - *Mitigation:* The Flutter application strictly disables the Attach to Order CTA if the target order state is anything other than UNPAID or PAYMENT_PENDING. If the order is already marked PAID, the application disables attachment and only allows the Issue Auto-Refund pathway.
