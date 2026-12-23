AegisTill Mobile Point-of-Sale (Flutter) Engineering Architecture & Component Specification

# 1. Screen Overview & Purpose

The **Terminal Boot, Attestation & Shift Open** screen operates as the primary security, cryptographic integrity, and state-recovery gatekeeper before any cashier or operator is granted access to the point-of-sale register interface.

Its primary objectives are:

- **Enforce Platform Integrity:** Validate hardware-backed attestation (Google Play Integrity API / iOS App Attest), ensuring the app has not been tampered with, hooked, or executed within an untrusted, rooted, or emulated environment.

- **Prevent Replay and Financial Desync:** Confirm cryptographic device-to-SIM binding and calibrate the terminal's secure monotonic clock against trusted network time to prevent time-tampering attacks.

- **Resolve Dangling Ledger Transactions:** Execute an automatic pre-login recovery sequence across the Write-Ahead Log (WAL). If the application or device crashed, lost power, or underwent a forced OS update during an incomplete Electronic Data Capture (EDC) or QR transaction, the terminal reconciles the intent before taking new orders.

- **Establish Traceable Shift Custody:** Securely authenticate the operating cashier, enforce rate-limited PIN verification, capture opening drawer balance (float), and provision an attested shift session.

# 2. UI Elements & Layout (What Should Exist on Screen)

The interface is structured into four functional zones: the Top Status Bar, the Pre-Flight Integrity Card, the Cashier Authentication Panel, and the Conditional Recovery & Lockout Overlays.

## 2.1 Top Status Bar

A persistent, non-interactive (or tap-to-diagnose) header zone across the top of the viewport:

- **Terminal ID:** Displays device provisioning label (e.g., TID: AGT-9942-ID) with an encrypted tap-to-copy hash for field support.

- **Store / Branch Metadata:** Displays organizational context (e.g., Branch \#104 - Jakarta Grand Central).

- **Network Status Pill:** Multi-state indicator based on active connectivity:

  - *Online (Green):* Connected to core cloud edge via secure WebSocket/mTLS.

  - *Degraded (Amber):* High latency (\>1,200 ms) or cloud unreachable, fallback local peer mesh available.

  - *Offline (Slate/Grey):* No outbound route; offline fallback rules enforced.

- **Monotonic Clock Drift Indicator:**

  - *In Sync:* Pill stating Synced (Δ ±0.2s).

  - *Skew Warning:* High-contrast amber/red alert pill (e.g., Clock Skew: +42s \[Syncing\]) disabling login CTAs until reconciled.

## 2.2 Pre-Flight Integrity Checklist Card

An automated, visual system diagnostic card executed on cold and warm boot sequences:

| Diagnostic Check | Visual Elements | Success State | Failure State |
|----|----|----|----|
| **Device Attestation & Root/Jailbreak** | Shield icon with spinning pulse during evaluation | Green checkmark: "Hardware Attested & Secure" | Red shield: "Security Violation: Tampered Device" (Fatal) |
| **SIM / Hardware Binding** | Microchip icon | Green checkmark: "Hardware Key & ICCID Validated" | Red cross: "Hardware ID Mismatch Detected" (Fatal) |
| **Server Time Sync** | Clock icon with delta offset | Green checkmark: "Monotonic Offset Verified" | Amber/Red cross: "Drift Exceeds Policy (\>2.0s)" |
| **Local WAL Recovery Scan** | Storage journal icon | Green checkmark: "WAL Clean: 0 Dangling Intents" | Amber pulse: "1 Unconfirmed EDC Payment Found" |

## 2.3 Cashier Authentication Panel

The operational quadrant where cashiers claim physical custody of the register:

- **Cashier ID Selector / Input:** Searchable drop-down for provisioned branch staff, or an entry field supporting 1D/2D employee badge scanning via integrated hardware scanners or camera.

- **Numeric PIN Pad:** A keypad with configurable layout randomization (anti-shoulder surfing) supporting 4-to-6 digit cashier PINs with obscured entry dots.

- **Peripheral Status Indicators:** Compact inline pills showing live peripheral readiness:

  - EDC Terminal: Connected (Bluetooth MAC: 88:C6:22:A1)

  - Receipt Printer: Ready (ESC/POS Paper OK)

- **Shift Opening Float Input:** Currency-masked input field (e.g., IDR / USD) capturing starting physical cash drawer funds, defaulting to branch policy defaults or prior closing drop amounts.

- **"Open Shift" CTA Button:** Primary action button. Disabled until:

  - Pre-Flight checklist passes.

  - Cashier ID and PIN are validated.

  - Float value is non-empty.

  - Any dangling WAL items are completely resolved.

## 2.4 Conditional Overlays & Modals

### Boot Recovery Modal / Banner (Conditional)

Triggers when the WAL scan detects an IN_FLIGHT payment record on application start:

- **Header:** "Unresolved Transaction Detected."

- **Detail Grid:** Timestamp of crash, Target Amount, Idempotency Reference, Target EDC Serial Number.

- **Live Action Status:** Real-time state progress indicating Querying Gateway Acquirer... followed by Reversal Issued (ISO-8583 0400) or Transaction Confirmed (Printing Receipt).

- **Action Footer:** Locked until reversal or settlement settles; provides an "Acknowledge & Continue" button upon terminal resolution.

### Lockout / Velocity Alert Banner (Conditional)

Triggers when cashier PIN submission threshold limits are breached:

- **Lockout Timer Card:** Displays remaining cooldown (e.g., Terminal Locked: 04:59 remaining).

- **Monotonic Validation:** Operates strictly on monotonic elapsed uptime, rejecting local wall-clock shifts.

- **Supervisor Override CTA:** Launches camera scanner to ingest an authorized Manager QR override payload or cryptographic TOTP emergency unlock key.

# 3. User Journey & Interaction Flow (How the User Will Use It)

\[ Cold / Warm App Launch \]

│

▼

\[ Step 1: Pre-Flight Integrity Execution (\<1.5s) \]

├── Platform Integrity & Keystore Check

├── SIM / Hardware Binding Verification

├── Monotonic Clock Delta Synchronization

└── Local WAL Scan

│

├───\[ Dangling IN_FLIGHT Intent Found? \]

│ │

│ YES

│ ▼

│ \[ Step 2: Boot Recovery Sequence \]

│ ├── Lock UI Access

│ ├── Query Gateway / EDC State

│ ├── Auto-Reverse or Confirm

│ └── Cashier Acknowledges

│ │

│◄──────────────┘

NO

│

▼

\[ Step 3: Cashier Authentication & Shift Provisioning \]

├── Input Cashier ID & Enter PIN

├── Verify EDC & Printer Status Pills

├── Enter Opening Cash Float

└── Tap "Open Shift"

│

▼

\[ Navigate to Active Register Screen \]

## Detailed Interaction Sequences

### Step 1: Automated Integrity Checks

- Cashier boots or wakes the AegisTill POS terminal.

- The application runs the PreFlightIntegrityBloc.

- Status icons transition dynamically from loading indicators to green checks within 1.5 seconds.

- The system retrieves secure network time, calculates monotonic offset, and checks the local encrypted SQLite WAL.

### Step 2: Unresolved Transaction Settlement (Exceptional Path)

- If an interrupted transaction is discovered in the WAL, the BootRecoveryModal renders as a modal barrier.

- The UI prevents user dismissal while background services dispatch an ISO-8583 / REST status inquiry against the payment processor using the idempotency key saved prior to the interrupted transaction.

- If unconfirmed, an automatic reversal is transmitted. A summary receipt prints automatically, displaying REVERSAL CONFIRMED - VOID.

- The cashier taps "Acknowledge & Continue" to clear the modal.

### Step 3: Shift Opening

- Cashier selects their profile and enters their numeric PIN.

- Cashier inspects peripheral indicators (Printer: Green, EDC: Green).

- Cashier keys in the physical float count in the drawer.

- Cashier taps "Open Shift." The terminal signs the shift token with the local keystore, dispatches a shift open event to the backend, and transitions to the main register catalog.

# 4. Edge Cases Handled on This Screen

## 4.1 Crash Before EDC Acknowledgement

- **Scenario:** The terminal displays "Tap Card," the customer presents the card, the EDC completes the balance deduction, but before the EDC can transmit the authorization payload to the AegisTill tablet via Bluetooth, the app is killed (e.g., battery detachment, sudden OS termination).

- **Mitigation:** The application writes every payment intent to the WAL in the state IN_FLIGHT_AWAITING_ACK *before* delegating control to the EDC. On the subsequent boot, BootRecoveryService detects this record, contacts the EDC integration layer via a handshake inquiry using the original terminal_rrn and idempotency_key, and executes an ISO-8583 message 0400 reversal or captures the missing receipt payload, preventing duplicate customer deductions.

## 4.2 Forced App Update During Active Payment

- **Scenario:** The mobile device management (MDM) profile or Google Play auto-updates the app while an asynchronous digital wallet (e.g., QRIS, LinePay) payment is pending resolution.

- **Mitigation:** Transaction references, merchant order IDs, and cryptographic nonces are committed to disk before displaying customer-facing payment screens. When the new app binary boots for the first time, its database migration runner executes, preserves the WAL state, detects the open intent, queries the acquiring engine, and resolves the order before allowing any cashier to initiate a new session.

## 4.3 Terminal Clock Skew & Tampering

- **Scenario:** An unauthorized user modifies the system settings to set the clock back 3 hours to allow an expired cashier shift token, or the system RTC battery fails, resetting epoch to 1970.

- **Mitigation:** AegisTill does not rely on Android/iOS wall-clock time (DateTime.now()). At boot, it polls the central server via an authenticated NTP/HTTPS head response, captures monotonic uptime (SystemClock.elapsedRealtime()), and computes:\
  \$\$\text{TrueTime} = \text{ServerEpoch}*{\text{sync}} + (\text{CurrentMonotonicUptime} - \text{MonotonicUptime}*{\text{sync}})\$\$

- If the terminal cannot contact the server and the drift between wall time and stored monotonic expectations exceeds policy thresholds (\>2.0 seconds), the screen locks with a Clock Skew Error, blocking shift creation until a cryptographic time-check completes.

## 4.4 Device Swap, SIM Swap, or Root Injection

- **Scenario:** The physical SD card or storage partition is cloned to an unapproved terminal, or a SIM card with a non-whitelisted ICCID is inserted, or Magisk/Frida is loaded into memory.

- **Mitigation:** Pre-flight checks compute a digest using the hardware secure enclave (AndroidKeyStore / Apple Secure Enclave) and query platform APIs for ICCID binding. If root hooks are identified or keystore tokens fail validation, AegisTill executes a defensive zeroization routine: cached JWTs, sensitive local SQLite records, and offline master keys are immediately wiped. A telemetry alert is dispatched, and the UI shifts to a hard lockdown screen.

## 4.5 PIN Brute Force & Velocity Protection

- **Scenario:** An attacker repeatedly guesses supervisor or cashier PINs while operating offline.

- **Mitigation:** The screen implements an exponential backoff state machine backed by monotonic tick timing:

  - Attempts 1–3: Standard failure message with remaining attempts.

  - Attempt 4: 30-second progressive delay; keyboard input disabled.

  - Attempt 5: 5-minute lockout.

  - Attempt 8: Terminal Hard Lockdown; local state locked until unlocked via a cryptographic Supervisor Override QR containing a one-time authorization signature signed by the merchant back-office portal.

# 5. Limitations & Tradeoffs

## 5.1 Blocking Boot Recovery vs. Register Availability

- **Tradeoff:** Forcing a synchronous network inquiry during boot recovery guarantees zero duplicate payments or orphaned EDC approvals. However, in regions with intermittent cellular coverage, this introduces a 3-to-10 second operational delay on app restarts.

- **Mitigation:** If network resolution fails after a strict 15-second timeout, the system surfaces a "Defer to Exception Desk" supervisor bypass button. This marks the transaction record as MANUAL_AUDIT_REQUIRED, locks that specific transaction reference from being processed on this terminal, and enables the cashier to proceed with shift opening.

## 5.2 Attestation Network Connectivity Constraints

- **Tradeoff:** Validating platform authenticity through remote hardware attestation (Google Play Integrity API) requires an active internet connection to evaluate cryptographic tokens against Google servers.

- **Mitigation:** Purely offline retail terminals leverage a signed local authorization certificate with a strict 24-hour Time-To-Live (TTL). Once the 24-hour validity window expires, the terminal blocks shift creation until connectivity is restored and an online attestation token is exchanged.

## 5.3 Automated Testing & Staging Environment Overhead

- **Tradeoff:** Enforcing strict anti-tampering, emulator detection, and root-blocking limits automated UI testing pipelines (e.g., standard Android emulators on CI/CD nodes will fail the Pre-Flight checklist).

- **Mitigation:** The engineering team maintains a dedicated build flavor (flavor: staging_mock_attestation) configured with compile-time flags that mock attestation contracts with deterministic cryptographic stubs. Production builds (flavor: production) strictly enforce zero-tolerance native security hooks.
