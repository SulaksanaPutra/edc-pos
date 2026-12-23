AegisTill Flutter mPOS Architectural & Interface Specification

# 1. Screen Overview & Purpose

The Payment Execution screen serves as the mission-critical active transaction view within the AegisTill Flutter mPOS ecosystem. It orchestrates external Electronic Data Capture (EDC via Bluetooth/USB/Serial HAL), dynamic QRIS generation, and cloud-native e-wallet checkouts.

To maintain absolute financial integrity under hostile edge network environments and arbitrary peripheral disconnects, this screen operates as an event-driven frontend client backed by:

- A local Write-Ahead Log (WAL) for persistent state journaling prior to external hardware or network handoffs.

- A client-side Monotonic Finite State Machine (FSM) enforcing that payment leg states progress exclusively forward through valid terminal states.

- A Distributed Saga Coordinator designed to manage atomic multi-tender payments (split-tender) by sequencing authorizations, fund reservations, and automated compensating reversals without risking double-charges or orphan holds.

# 2. UI Elements & Layout

The UI adapts dynamically to single-tender transactions and multi-tender splits while adhering to a defensive design posture that visually surfaces transaction pipeline stages to cashiers.

## 2.1 Component Blueprint

| UI Component | Visual Elements | Behavioral Rules & State Mappings |
|----|----|----|
| Saga Progress Stepper | Multi-step status bar rendered at screen top. Nodes represent discrete payment legs (e.g., Leg 1: Wallet Hold, Leg 2: EDC Card). | Badges reflect real-time leg states: INITIATED (neutral grey), IN_FLIGHT (pulse blue), UNKNOWN_TIMEOUT (caution amber), PAID (solid slate), and COMPENSATING (soft plum). Interacting with previous steps is locked to avoid out-of-order executions. |
| Dynamic Payment Canvas: EDC Mode | Primary execution zone when credit/debit card is active tender. Displays Lottie animation for contactless tap / chip insertion. | Telemetry sub-header updates dynamically from the EDC Hardware Abstraction Layer (HAL): "Waiting for card", "Reading chip — Do not remove", "Authorizing with issuer...". Hardware error alerts banner top-center on read collisions. |
| Dynamic Payment Canvas: QRIS Mode | Displays a vector QR code with high-contrast quiet zones, issuer brand markers, and an auto-refresh ticker. | Displays a monotonic countdown timer synchronized against the server network offset (ntp_delta). Includes a secondary "Check Status" button governed by a local 5-second exponential debouncing throttle. |
| Unknown Outcome Recovery Overlay | Full-screen blocking modal overlay with high-visibility amber header: "Payment Status Unknown — Do NOT Re-charge Yet". | Replaces standard generic error toasts during network partition or EDC peripheral drop. Renders a live poll progress indicator (attempt count and interval). Unlocks a guarded "Force Reversal / Void Inquiry" button only after max backoff retries deplete. |
| Cancel / Abort Control | Secondary action bar placed at the screen base. Contains "Cancel Transaction" text CTA. | Hard-disabled whenever the FSM enters READING_CHIP, AUTHORIZING, or critical write phases. If tapped during an uncommitted split-tender workflow, the screen disables all inputs and runs compensating hold releases. |

## 2.2 Wireframe Hierarchy

+-------------------------------------------------------------+

\| \[\<- Back (Guarded)\] Payment Execution Step: 2 of 2 \|

+-------------------------------------------------------------+

\| SAGA STEPPER: \[Leg 1: QRIS - PAID\] -\> \[Leg 2: EDC - IN_FLIGHT\] \|

+-------------------------------------------------------------+

\| \|

\| DYNAMIC PAYMENT CANVAS \|

\| \|

\| \[ Animated Chip / Contactless Graphic \] \|

\| \|

\| "Reading chip — Do not remove" \|

\| Total Due: IDR 150,000 \|

\| \|

+-------------------------------------------------------------+

\| \[!\] OVERLAY SLOT (Activated on UNKNOWN_TIMEOUT): \|

\| "Payment Status Unknown — Do NOT Re-charge Yet" \|

\| Probing network status: Attempt 2 of 5 (Next in 4s)... \|

+-------------------------------------------------------------+

\| \[ Cancel Transaction (Disabled During HAL Write) \] \|

+-------------------------------------------------------------+

# 3. User Journey & Interaction Flow

Cashier Action / Event AegisTill Core Logic Hardware / Gateway

\| \| \|

\|--- Selects Payment Method ----\>\| \|

\| \|-- Write WAL (INITIATED, UUIDv7)\|

\| \|-- Lock Nav & Mutation Guards -\>\|

\| \|-- Request Payment Frame ------\>\| \[EDC Terminal / QR GW\]

\| \| \|

\|\<-- Renders Dynamic Canvas -----\| \|

\| \| \|

\|=== \[ Customer Taps Card or Scans Dynamic QR Code \] =============\|

\| \| \|

\| \|\<-- Telemetry: READING_CHIP ----\|

\|\<-- "Do Not Remove Card" -------\| \|

\| \|\<-- Telemetry: AUTHORIZING -----\|

\|\<-- "Authorizing with Issuer" --\| \|

\| \| \|

\| \|\<-- Response: 00_APPROVED ------\|

\| \|-- Monotonic FSM -\> PAID \|

\| \|-- Flush WAL Record -\> COMMITTED\|

\| \|-- Saga: Finalize Split Legs --\>\|

\|\<-- Route to Screen 04 (Receipt)\| \|

## Step 1: Pre-Execution Journaling

Upon cashier confirmation of tender selection, the screen generates a monotonic UUIDv7 idempotency_key. The application serializes the transaction parameters (order_id, tender_index, amount, idempotency_key, timestamp) directly into SQLite WAL before opening sockets or serial ports. Navigation back buttons and tender mutation drawers are locked.

## Step 2: Canvas Presentation & Telemetry

The payment canvas initiates peripheral orchestration via the EDC HAL or transmits an upstream payment intent for dynamic QRIS. The canvas establishes hardware telemetry streaming, consuming raw peripheral state frames and rendering them into the telemetry sub-header ("Card Detected", "Card PIN Entry Initiated", "Cryptogram Verification").

## Step 3: Atomic Finalization & Route

Upon receipt of an ISO-8583 approval (00) callback, signed webhook, or terminal verification packet, the screen FSM evaluates the transition. If valid, the FSM transitions to PAID, marks the local WAL entry as finalized, commits prior legs held in escrow, triggers an audit event log, and transitions the client to Screen 04 (Receipt Presentation).

## Step 4: Deterministic Recovery Sequence

If communication degrades mid-transaction, the UI transitions to an un-cancellable state machine sub-branch (UNKNOWN_TIMEOUT). Generic dismissible error dialogs are suppressed. The screen handles recovery actions in the background while instructing the cashier to wait, eliminating split-second assumptions that produce accidental double billing.

# 4. Edge Cases Handled on This Screen

## 4.1 Charge Request Timeout (UNKNOWN_TIMEOUT)

If a charge request to the gateway or serial command to the EDC terminal times out before returning a concrete success or decline frame, the screen transitions to UNKNOWN_TIMEOUT rather than FAILED.

- The UI disables all payment method re-selection buttons to block parallel retries for the same order.

- A background exponential backoff polling service is triggered (t = 2s, 4s, 8s, 16s).

- The retry button remains locked until the server confirms the original intent was DECLINED, or until an explicit REVERSED confirmation returns.

## 4.2 Duplicate Retries via WAL-Anchored Idempotency

Flaky Wi-Fi reconnects, Bluetooth drops, or offline-sync queue sweeps could trigger duplicate network attempts. Every repeated call from the execution layer reuses the identical idempotency_key established in Step 1. The remote processing gateway matches this key, short-circuits the authorization flow, and returns the cached outcome of the initial charge without touching the issuer network a second time.

## 4.3 Monotonic FSM Evaluation vs. Out-of-Order Webhooks

Asynchronous infrastructure may deliver a delayed PENDING webhook after an EDC success callback or active polling thread has marked the screen as PAID. Every incoming event must clear a strict rank evaluation:

\$\$\text{INITIATED (0)} \< \text{PENDING (1)} \< \text{AUTHORIZED (2)} \< \text{PAID (3)} \< \text{SETTLED (4)}\$\$

Any incoming message whose ordinal rank is lower than or equal to the current canvas FSM state—or whose event_sequence is stale—is dropped, logged to diagnostic storage, and discarded from the UI pipeline.

## 4.4 Split-Tender Saga Compensation

In multi-tender flows (e.g., Leg 1: E-Wallet IDR 50,000; Leg 2: EDC Card IDR 100,000), Leg 1 enters a soft-reserved HELD state. If Leg 2 fails via unrecoverable card decline or terminal freeze, the Saga coordinator initiates a compensating RELEASE_HOLD task for Leg 1. This rollback job is tracked in the WAL and runs until the wallet service acknowledges release, protecting customer funds from dangling holds.

\[Leg 1: Wallet Hold\] ---\> SUCCESS (Funds Reserved)

\|

\[Leg 2: EDC Card\] ---\> FAILED / EXHAUSTED TIMEOUT

\|

\[Saga Coordinator\] ---\> Invokes Compensation Pipeline

\|-- Job: RELEASE_HOLD (Leg 1)

\|-- Persist Job to SQLite WAL

\|-- Await Ack -\> Set Canvas to CANCELLED

## 4.5 Interrupted Card Read

If a customer pulls their EMV chip card prior to cryptogram delivery, taps multiple NFC passes simultaneously, or bounces the card on the reader:

- The EDC HAL traps low-level event codes (CARD_REMOVED_EARLY, MULTI_CARD_COLLISION).

- The UI displays an inline banner prompt: "Card read interrupted. Please present one card and hold steady."

- The screen executes an immediate session reset on the peripheral without altering order values or generating a new database billing cycle.

## 4.6 Late QRIS Settlement Post-Timer Expiry

The on-screen QR code decrements down to T-0 based on synchronized server clocks. At zero, the code is hidden behind an expired mask. If a customer authorizes payment on their personal banking app seconds after local expiry:

- A background event listener maintains a connection to the payment_intent_id for an extended 60-second grace buffer.

- If a late PAID payload arrives while the terminal shows expired, the canvas catches the state change, displays "Payment Received Post-Expiry", and routes the cashier to Screen 05 (Exception Desk) with pre-populated actions to link the orphan payment to the order or issue an automated reversal.

## 4.7 Mid-Flight Account Freeze / KYC Downgrade

If the merchant account permissions are altered or suspended upstream while the payment screen is loaded:

- Inbound and outbound capabilities decouple cleanly.

- Outbound authorization attempts fail immediately with a compliance notice ("Account restricted from acquiring new volume").

- Inbound and compensating transactions (in-flight void inquiries, hold releases, reversals) continue processing so stranded customer funds are not permanently locked on customer ledgers.

# 5. Limitations & Tradeoffs

## 5.1 Delayed Retry Enforcement vs. Counter Throughput

- Friction: During an UNKNOWN_TIMEOUT incident, the cashier is locked out of tapping "Try Again" for roughly 10 to 30 seconds while the system executes deterministic inquiries.

- Rationale: While this delay introduces temporary friction at checkout, it prevents cashiers from re-initiating charges that cause duplicate debits, merchant dispute fees, and customer friction.

## 5.2 Emulated Idempotency on Legacy Serial EDC Terminals

- Constraint: Certain older EDC units operating over RS-232 serial or legacy Bluetooth SPP do not accept an arbitrary software idempotency UUID in their payload schemas.

- Mitigation Strategy: The system emulates idempotency at the hardware boundary. The screen maps the UUIDv7 to an internal combination of invoice_number and Systems Trace Audit Number (STAN). If an interruption occurs, the terminal performs an automated boot-time inquiry against that specific STAN before unlocking further POS commands.

## 5.3 Temporary Fund Reservations During Multi-Leg Network Loss

- Constraint: Multi-tender checkout requires holding balances (such as gift cards, reward points, or e-wallets) while physical cards run through local terminals. Complete app power death during this step can leave Leg 1 funds reserved.

- Mitigation Strategy: Reservations require a server-enforced Time-To-Live (TTL, standard 180 seconds). If AegisTill fails to post a final commit message before the lease expires, the backend datastore releases the hold automatically without cashier intervention.
