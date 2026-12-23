AegisTill Flutter mPOS Technical Specification — Client UI Layer & Transaction Resilience Architecture.

# 1. Screen Overview & Purpose

The **Receipt, Printer Recovery & Offline Queue** screen functions as the terminal post-authorization view in the checkout journey. Its core objective is to decouple payment capture from physical peripheral execution. Under standard mPOS setups, hardware printer failures directly induce perceived transaction failures or stall checkout lanes; this interface guarantees that a jammed paper feed, thermal head overheating, or depleted accessory battery cannot stall or reverse an approved sale.

In addition to hardware isolation, the screen incorporates an operational control surface for the local Write-Ahead Log (WAL) offline queue. It affords cashiers real-time visibility into local queue capacity, cumulative liability caps, and replay reconciliation during degraded store connectivity scenarios.

# 2. UI Elements & Layout (What Should Exist on Screen)

The layout uses a structured vertical hierarchy with an integrated sticky action footer and top-bar telemetry chips.

## 2.1 Navigation Bar & Offline Telemetry Pill

- **Offline Status Pill (Top Bar):** Shows real-time connection state (ONLINE green dot or OFFLINE SYNC PENDING amber badge). Tapping expands the Offline Queue Manager sheet.

- **Store & Terminal Identifiers:** Subtle alphanumeric labels containing Terminal ID (TID) and current Operator ID.

## 2.2 Payment Confirmed Hero Banner

- **Visual Anchor:** High-visibility confirmation container with a soft emerald surface (#ECFDF5), deep slate border, and clear state iconography.

- **Confirmation Amount:** Formatted total value in localized currency (e.g., Rp 175.000).

- **Transaction Metadata Grid:**

  - **Payment Method:** Card scheme brand icon / Cash badge / Digital Wallet identifier.

  - **Masked PAN / Account:** e.g., •••• 8821 (for card transactions).

  - **Approval Code / RRN:** 6-character auth code and 12-digit Retrieval Reference Number.

  - **Order / Receipt ID:** Human-readable POS identifier mapped to the immutable transaction UUID.

## 2.3 Printer Status & Recovery Card

A dynamic state card wired directly to the ReceiptPrinterDriver event stream.

| State Element | Visual Appearance | Trigger Condition |
|----|----|----|
| **Status Indicator** | Pulsing slate dot or static icon | Reflects underlying peripheral driver state. |
| **Status Copy** | Clear header + subtext | "Printing...", "Printed Successfully", or "Hardware Fault". |
| **Fault Alert Sub-pane** | Amber/crimson warning frame | Triggered on PAPER_OUT, LID_OPEN, LOW_BATTERY, or BLUETOOTH_TIMEOUT. |
| **Recovery CTAs** | Action button row | Horizontal layout housing primary and secondary recovery triggers: |

- **Retry Print:** Re-dispatches ESC/POS payload to the current active peripheral endpoint.

- **Switch Printer:** Opens bottom drawer targeting paired Bluetooth/LAN ESC/POS devices.

- **Queue Reprint for Later:** Flags receipt record in SQLite database as PENDING_REPRINT and dismisses alert.

## 2.4 Instant Digital Receipt Fallback

- **Interactive QR Code Canvas:** Dynamic SVG vector rendering a URL link to hosted receipt PDF (or compressed compact CBOR/JSON when operating without uplink).

- **Multi-Channel Dispatch Form:**

  - Segmented channel selector: WhatsApp, SMS, and Email tabs.

  - Masked text entry field prepopulated with customer profile values when available.

  - Icon button: "Send Digital Receipt" with optimistic dispatch animations.

## 2.5 Offline Queue Manager Panel

Accessible via top-bar telemetry pill or swipeable slide-up bottom sheet:

- **Exposure & Cap Meters:**

  - **Transaction Count:** Fractional progress display (e.g., 3 / 10 Offline Txns).

  - **Value Exposure:** Monetary meter (e.g., Rp 450.000 / Rp 2.000.000 Cap).

- **Queue List View:**

  - Scrollable list of local authorizations pending network replay.

  - Columns: Monotonic Timestamp, Transaction UUID, Masked Instrument, Amount, TTL Countdown.

  - State Badges: QUEUED, SYNCING, SETTLED, DECLINED_ON_REPLAY, EXPIRED.

- **Sync Controls:**

  - Explicit "Sync Now" trigger button (disabled when physical link layer is down).

  - Filter toggle: "All Queue" vs. "View Declined Replays".

## 2.6 Primary Footer CTA

- **"New Sale" Button:** High-contrast, full-width primary button. Positioned permanently at screen bottom.

- **State Behavior:** Always enabled the moment payment is safely captured into the local WAL, completely unbound from printer driver execution states.

# 3. User Journey & Interaction Flow

\[Payment Capture Successful\]

│

▼

\[Commit Txn to Local WAL Database\] ──► (State: PAID / CAPTURED)

│

├─────────────────────────────────────────────┐

▼ ▼

\[Asynchronous Print Dispatch\] \[Render Screen 04 UI\]

│ │

┌─────┴───────────────┐ ├─► Display "PAID" Hero Banner

│ │ ├─► Expose Digital Receipt QR

▼ ▼ └─► "New Sale" Button ALWAYS ENABLED

\[Success\] \[Failure\]

│ │

▼ ▼

"Printed OK" "Printer Fault"

│ │

│ ├─► Cashier Action: Tap "Retry Print" (after fixing paper/lid)

│ ├─► Cashier Action: Tap "Switch Printer" (reroute ESC/POS)

│ └─► Cashier Action: Tap "New Sale" (Leaves receipt in queue)

## Detailed Execution Steps

- **Step 1: Authorization & Asynchronous Dispatch**

  - The payment kernel processes the transaction. Upon receiving an authorization response (or validating an offline transaction against local merchant risk parameters), the state machine executes an atomic database commit into the local Write-Ahead Log (WAL).

  - As soon as write persistence is verified, the UI shifts to Screen 04. The background layer simultaneously registers a print task with ReceiptPrinterDriver.

- **Step 2: Nominal Flow (Zero Fault)**

  - The printer status card reflects "Printing...", followed by "Printed Successfully" within 1.5–3.0 seconds.

  - The cashier detaches the thermal paper slip, passes it to the customer, and taps "New Sale". The terminal clears navigation stack memory and initializes the catalog view.

- **Step 3: Hardware Exception Mitigation Flow**

  - If the thermal paper runs out mid-feed, the peripheral driver fires an event returning PrinterStatus.ERROR_PAPER_EMPTY.

  - The Printer Card morphs into its fault variant without blocking the rest of the UI.

  - The cashier can:

    - Refill paper and hit "Retry Print".

    - Point the terminal screen toward the customer to let them scan the Digital Receipt QR.

    - Tap "New Sale" immediately to service the next customer in line. The unprinted job is flagged PENDING_REPRINT in local storage for later retrieval via POS terminal logs.

- **Step 4: Degraded Network / Offline Mode Monitoring**

  - When executing transactions in offline mode, every authorized sale decrements the available offline exposure limits.

  - The cashier monitors the top-bar indicator to verify that transaction count and velocity remain inside merchant parameters.

  - If connectivity recovers while this screen is active, the synchronization client executes an immediate background replay, updating queued statuses in real time.

# 4. Edge Cases Handled on This Screen

## 4.1 Post-Approval Printer Failures

- **Strict Decoupling from Payment FSM:** Receipt printing is treated as an auxiliary peripheral process. A printer timeout, lid sensor actuation, or mechanical gear failure will never trigger a transaction void, auto-reversal, or rollback.

- **Idempotent Duplicate Tagging:** The raw print payload is stored in the terminal database alongside an incremental integer counter: print_count. The initial execution sends raw data with standard metadata. Any subsequent execution via "Retry Print" or historical terminal logs injects a bold header: \*\*\* DUPLICATE COPY / REPRINT \*\*\* and includes an audit log string indicating original transaction timestamp vs reprint timestamp to prevent duplicate receipt fraud.

## 4.2 Offline Queue Drift & Settlement Integrity

- **Deterministic Risk Parameter Bounds:** The local engine enforces four non-negotiable boundaries before queue insertion:

  1.  *Max Offline Transaction Count:* Max limit of queued sales without network acknowledgment.

  2.  *Max Single-Ticket Amount:* Ceiling for any single offline charge.

  3.  *Max Cumulative Offline Exposure:* Total aggregate un-synced value cap.

  4.  *Monotonic Time-to-Live (TTL):* All queued records monitor system uptime via CLOCK_MONOTONIC elapsed time rather than local wall-clock time, rendering OS date/time tampering ineffective at preventing TTL expiration.

- **Ordered FIFO Sync Pipeline:** When network availability is re-established, the sync daemon replays authorizations strictly in the order they were committed to disk (First-In, First-Out), utilizing the original client-generated idempotency_key to eliminate accidental double charges.

- **Declined-on-Replay Quarantining:** If a queued transaction declines during online replay (e.g., stale card blacklist or payment account blocked), it is marked as DECLINED_ON_REPLAY, and a persistent notification is pinned to the Offline Queue Manager. The record is flagged with a red badge and routed to the merchant Exception Desk for administrative collection, ensuring uncollected transactions never disappear silently.

# 5. Limitations & Tradeoffs

- **Merchant Credit Risk vs. Operational Continuity:**

  - *Tradeoff:* Enabling offline transaction capture allows checkout lines to continue moving during ISP or payment switch outages, but inherently shifts credit risk onto the merchant if an account is invalid or lacks funds upon replay.

  - *Mitigation:* The system enforces strict, merchant-configured offline limits and disables offline transactions for payment types requiring synchronous gateway validation (such as dynamic QRIS or digital wallet push-authorizations).

- **Digital Receipt Channel Availability:**

  - *Limitation:* Dispatching receipts via WhatsApp, SMS, or Email gateways requires an active external HTTP interface.

  - *Mitigation:* Under total connectivity loss, cloud messaging fields display an offline warning badge. The interface falls back to rendering an offline-capable, high-density 2D QR code encoding compressed receipt text (JSON-LD over zlib) that the customer's smartphone camera can read and parse without an active internet connection.

- **Mid-Page Hardware Jam Accounting:**

  - *Tradeoff:* Marking every subsequent print request with \*\*\* DUPLICATE COPY \*\*\* ensures strict compliance with commercial fraud standards, but can produce an awkward customer experience if the initial receipt tore or jammed after printing only the header.

  - *Mitigation:* Because the terminal hardware layer cannot reliably verify if individual characters passed the thermal printhead once a mechanical jam occurs, the device updates print_count in the WAL immediately prior to transmitting raw bytes across the serial/Bluetooth buffer. All manual reprints will display the duplicate banner to maintain audit trail integrity.
