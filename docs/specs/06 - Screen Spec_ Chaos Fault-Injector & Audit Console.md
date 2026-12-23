Technical layout, interaction architecture, and runtime behavior for the AegisTill chaos engineering and live audit instrumentation console.

# 1. Screen Overview & Purpose

The Chaos Fault-Injector & Audit Console serves as the staging and demonstration centerpiece of AegisTill, differentiating the architecture from conventional POS applications. It provides engineers, QA leads, and enterprise stakeholders an operational cockpit to inject any of the 19 critical real-world payment, hardware, network, and security faults live.

Users observe the system's Write-Ahead Log (WAL), Finite State Machine (FSM), and Hardware Abstraction Layer (HAL) detect anomalies, halt catastrophic failures, and self-heal in real time. To protect production workloads and guarantee zero surface area expansion, the screen and all underlying chaos injection interceptors are strictly compiled out of production binaries using Dart flavor declarations and compile-time constant flags (--dart-define=ENABLE_CHAOS=true).

# 2. UI Elements & Layout

The screen is organized into an operational dashboard consisting of sticky status indicators, partitioned fault control cards, a split-screen telemetry feed, and administrative reset triggers.

## Build Environment Guard Banner

- A persistent header bar rendered with a non-standard warning background (#FFFBEB, border \#FDE68A, text \#92400E).

- Displays label: **"STAGING / CHAOS MODE ONLY — DISABLED IN PROD"**.

- Contains a right-aligned build fingerprint chip displaying target flavor, engine commit hash, and active HAL driver configuration (e.g., MOCK_HAL_V2).

## Fault Scenario Toggles

Organized within collapsible grouped modules with explicit target metadata, parameter steppers, and active latch counts:

- **Network & API Faults:**

  - *Inject Charge Timeout (Unknown Outcome)*: Drops outbound response packet post-settlement dispatch.

  - *Fire Duplicate Retry*: Issues duplicate cryptographic idempotency keys across parallel asynchronous calls.

  - *Send Out-of-Order PENDING after PAID*: Simulates an asynchronous queue desynchronization.

  - *Delay QRIS Webhook (+15s Post-Expiry)*: Queues inbound gateway notification until after client-side state expiration.

- **Hardware Faults (Simulated HAL):**

  - *Trigger Early Chip Pull*: Sends EMV interrupt during application cryptogram generation.

  - *Simulate Multi-Card NFC Clash*: Dispatches ISO/IEC 14443 anti-collision failure signals.

  - *Jam Printer Post-Approval*: Emulates thermal head disconnect immediately after transaction ledger commit.

  - *Kill App Before EDC Ack (Hard Crash)*: Dispatches a low-level native process termination signal (SIGKILL) precisely prior to peripheral bus frame acknowledgement.

- **Ledger & Concurrency Faults:**

  - *Simulate Concurrent Wallet Spend Race*: Executes two simultaneous debit commands against identical account keys.

  - *Inject Split-Tender Leg 2 Decline*: Forces fatal authorization drop on secondary payment leg after primary leg captures.

  - *Trigger EOD Batch Count Mismatch*: Alters volatile transaction sequence IDs to force local/host reconciliation conflicts.

- **Security & Time Faults:**

  - *Skew Device Clock (+2 Hours)*: Artificially advances local Unix epoch to invalidate active HMAC/TLS tokens.

  - *Simulate Rooted Device / SIM Swap*: Mocks key attestation compromise and carrier network change hooks.

  - *Trigger Mid-Flight KYC Freeze*: Enforces mid-transaction authorization revocation based on compliance triggers.

## Live Telemetry & WAL Inspector

Split view occupying the lower viewport with dedicated tabs:

- **FSM & Communication Stream:** Real-time scrolling event log displaying state transitions (e.g., INITIATED -\> IN_FLIGHT -\> UNKNOWN_TIMEOUT -\> PAID), transactional idempotency identifiers, latency distributions, and sanitized payload streams. Every log line strictly enforces field-level zero-leakage masking across primary account numbers (PAN), track-2 payloads, and cardholder PIN blocks.

- **Double-Entry Ledger Live Viewer:** Monospaced table streaming ledger operations written directly into the local encrypted SQLCipher store.

| Sequence | Timestamp | Account (Dr) | Account (Cr) | Amount | Status | Hash Verification |
|----|----|----|----|----|----|----|
| \#8021 | 14:22:01.102 | 0101-CASH-DRAWER | 4100-SALES-CLEARING | 42.50 USD | COMMITTED | sha256:d8c2... |
| \#8022 | 14:22:01.119 | 4100-SALES-CLEARING | 2200-EDC-HOLDING | 42.50 USD | PENDING_ACK | sha256:f10a... |
| \#8023 | 14:22:04.004 | 2200-EDC-HOLDING | 1001-SETTLEMENT-RECOVERY | 42.50 USD | REVERSED | sha256:39ac... |

## Reset Sandbox State Action Area

- Sticky operational bar at the bottom containing:

  - Indicator summarizing total active fault injections (e.g., "3 Faults Active").

  - Secondary button: "Clear Active Injections".

  - Primary destructive action button: **"Reset Sandbox State"**. Triggers a local reset: clears the active Write-Ahead Log, rolls back orphaned ledger rows, wipes uncommitted caches, and resets all mock hardware state machines to their idle states.

# 3. User Journey & Interaction Flow

+-----------------------------------------------------------+

\| Step 1: Access & Configuration \|

\| Action: Developer/QA opens Chaos Drawer via 5-tap gesture \|

\| Result: Chaos Console renders; active faults selected \|

+-----------------------------+-----------------------------+

\|

v

+-----------------------------------------------------------+

\| Step 2: Transaction Execution \|

\| Action: Navigate to Screen 02 (Register); run checkout \|

\| Result: Interceptor tracks execution lifecycle \|

+-----------------------------+-----------------------------+

\|

v

+-----------------------------------------------------------+

\| Step 3: Lifecycle Hook Interception \|

\| Event: Fault fires (e.g. process hard crash before ACK) \|

\| Result: App abruptly terminates without corrupted state \|

+-----------------------------+-----------------------------+

\|

v

+-----------------------------------------------------------+

\| Step 4: Recovery & Audit Verification \|

\| Event: App launches into Screen 01 (Boot Recovery) \|

\| Result: Orphaned charge detected; auto-reversed; \|

\| Open Console to inspect verifiable audit trail \|

+-----------------------------------------------------------+



- **Step 1 (Activation):** The tester opens the Chaos Drawer by applying a 5-tap secret gesture on the register app bar (or tapping the Staging Floating Pill). The user selects **"Kill App Before EDC Ack (Hard Crash)"** and toggles **"Jam Printer Post-Approval"**. The active scenario indicators update to display armed intercepts.

- **Step 2 (Execution):** The tester returns to Screen 02 (POS Register), constructs a shopping basket, and taps "Charge Card". Payment processing proceeds through standard hardware abstractions.

- **Step 3 (Fault Execution):** At the exact moment the EDC driver receives terminal authorization but before it can write the completion acknowledgement, the native chaos hook executes dart:io exit(0). The application closes instantly, simulating a complete battery disconnection or kernel panic.

- **Step 4 (Recovery & Reconciliation):** The tester relaunches AegisTill. Screen 01 (Boot Recovery) initializes, reads the uncommitted WAL record, discovers the unacknowledged transaction, and automatically fires an idempotency-bound reversal payload to the processing network. The tester navigates back to Screen 06 to verify the complete FSM recovery cascade, double-entry reversal entries, and sanitized logs.

# 4. Edge Cases Handled on This Screen

- **Deterministic Validation of All 19 Failure Modes:** Eliminates reliance on external variables, unstable staging networks, manual cable extractions, physical thermal printer head sabotage, or scheduled banking maintenance windows. Scenarios run with zero test flakiness.

- **Verified PII/PAN Redaction Auditing:** Renders the actual raw logging buffer directly to the terminal view. Engineers can verify that internal serialization pipelines mask PAN values (\*\*\*\*\*\*\*\*\*\*\*\*4242), truncate track-2 data, and drop PIN/CVV blocks before any string touches device storage or telemetry pipes.

- **Concurrent Fault Collision:** Safely handles layered, overlapping chaos assertions (e.g., executing a network timeout concurrently with a printer jam). The system determines the dominant path (e.g., network failure takes precedence over receipt printing) and logs the recovery resolution clearly.

- **State Machine Desynchronization Detection:** If an injected fault forces the state machine into an undefined state, the UI updates with an error badge and displays a complete transition graph dump for rapid triage.

# 5. Limitations & Tradeoffs

- **Security Vulnerability via Production Binary Exposure (Tradeoff):** Inclusion of arbitrary fault injection, crash triggers, and live ledger inspection inside a production binary represents a severe attack vector.

  - *Mitigation:* The entire screen, its routes, and the supporting HAL interception layer are gated at the root compiler level using Dart constants (kDebugMode \|\| const bool.fromEnvironment('ENABLE_CHAOS')). In release compilation runs (flutter build --release), the tree shaker purges these classes entirely, preventing reverse engineering or exploit chaining.

- **Driver-Level Hardware Behavioral Gaps (Limitation):** The Simulated HAL acts at the service layer immediately above the transport driver. It tests the application's response to errors, timeout logic, and reconciliation state machines, but cannot emulate low-level OS USB/BLE packet drops, driver panics, or accessory protocol desynchronizations. Final enterprise certification must retain validation runs across physical EDC terminals and Bluetooth thermal hardware.

- **Engineering Overhead vs. Confidence ROI (Tradeoff):** Architecting, documenting, and maintaining an enterprise mock HAL alongside real-world hardware integrations adds an estimated 15% to 20% to baseline engineering cycles. However, this investment reduces regression rates, enables deterministic automated CI/CD integration suites, and provides sales-engineering teams with verifiable demonstration tools for enterprise evaluations.
