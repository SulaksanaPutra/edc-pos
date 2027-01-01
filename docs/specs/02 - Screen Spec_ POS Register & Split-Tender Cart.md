POS Flutter mPOS • Core Transaction Engine

# 1. Screen Overview & Purpose

The POS Register & Split-Tender Cart serves as the primary, high-throughput operating surface for cashiers. It is engineered to facilitate sub-second item entry, real-time calculation of taxes, merchant discount rates (MDR), and rounding corrections, as well as the deterministic configuration of complex split-tender payments.

Key operational objectives of this screen include:

- Facilitating rapid catalog traversal and physical barcode scanning.

- Real-time calculation of financial invariants using strict 64-bit integer arithmetic (minor units) to prevent fractional unit drift.

- Orchestrating split-tender checkouts across volatile and non-volatile payment rails (e.g., points, local e-wallets, integrated EDC terminals).

- Guaranteeing zero duplicate transactions via client-side write-ahead logging (WAL) and single-flight payment locks.

# 2. UI Elements & Layout (What Should Exist on Screen)

The layout uses an adaptive split-viewport architecture, rendering side-by-side panes on landscape tablets and a layered view with a bottom-sheet on compact portrait terminals.

## Persistent Header Indicators

The top status row maintains visibility of system health, active operator identity, and exception queues:

- **Active Cashier Chip:** Displays the authenticated cashier’s callsign and terminal identity (e.g., Cashier: Sarah K. \| POS-04). Tapping displays the session lock/switch dialog.

- **EDC Hardware Status:** A dynamic status icon displaying Bluetooth/IP connection to the physical card terminal:

  - Green: Connected & Handshake Verified (PAX-A920).

  - Amber: Handshake Stale / Reconnecting.

  - Slate/Strikethrough: Disconnected (blocks EDC split-tender leg options).

- **Thermal Printer Status:** Real-time state badge (Ready, Paper Low, Disconnected/Cover Open).

- **Exception Desk Counter:** A prominent badge displaying unacknowledged or interrupted transactions requiring supervisor intervention (e.g., Exception Desk: 2).

## Left/Top Pane — Product Catalog & Search

- **Barcode Scanner Button:** A persistent, high-contrast action that opens the integrated camera scanner or triggers the hardware imager via Honeywell/Zebra SDKs.

- **Category Tabs:** A horizontal scrollable list of categorized inventory segments with fixed-width visual targets.

- **Quick-Add Grid:** High-density tile matrix for fast-moving items:

  - Primary title and SKU snippet.

  - Minor-unit localized price display (e.g., Rp 45.000).

  - Inventory stock badge (suppressed if inventory tracking is disabled for the SKU).

- **Custom Amount Keypad Toggle:** Switches the catalog pane into an indexed Numpad mode for ad-hoc SKUs, open-price line items, or variable service fees.

## Right/Bottom Pane — Live Cart & Double-Entry Breakdown

- **Line Items List:**

  - SKU name, variant details, and unit price in integer minor units.

  - Quantity Stepper: Accessible touch targets for increment, decrement, and direct numerical entry.

  - Line-Level Discounts: Badge displaying applied rules (percentage or fixed minor-unit value) with an inline remove option.

- **Transparent Financial Summary:**

  - **Subtotal:** Sum of net line items in minor units.

  - **Tax:** Itemized display with an explicit badge indicating the applied rule (e.g., VAT 11% \[Banker's Round\]).

  - **Vouchers & Points:** Deductions rendered in negative values with rule annotations.

  - **Booking Credit:** Money the guest paid before the visit, such as a seat with a minimum spend. It is subtracted after tax and the amount to pay stops at zero. Shows the guest, the booking code, and the credit left.

  - **MDR / Payment Surcharge:** Calculated dynamically when surcharge-bearing rails are selected.

  - **Grand Total:** Highlighted display in integer minor units.

  - **Breakdown Accordion:** Collapsible drawer that exposes exact intermediate rounding residues and ledger debit/credit accounts.

## Split-Tender Orchestrator Drawer / Sheet

The orchestrator manages compound settlement configurations:

| Element | Description | Validation Rule |
|----|----|----|
| **Remaining Balance to Pay** | Large-scale callout displaying the unallocated portion of the Grand Total. | Must equal exactly 0 minor units to enable the execution CTA. |
| **Tender Leg Constructor** | Selection array to append settlement legs (Cash, QRIS, EDC Card, Loyalty Points). | Multiple instances of the same rail allowed (e.g., two cards). |
| **Leg Amount Inputs** | Auto-populates with remaining balance; supports manual fractional allocation. | Min: 1 unit; Max: Unallocated remainder. |
| **Visual Status Pills** | Real-time state indicator rendered per payment leg row: Pending, Held (Reserved), Captured, Released. | Enforces sequential execution guarantees. |

## Action Bar

- **Lock Order & Pay (Primary CTA):** Enforces single-flight locking, validates that remaining balance is zero, and dispatches the execution intent.

- **Close Bill:** Replaces the primary CTA when nothing is left to pay, for example when booking credit covers the whole bill. Not available to resellers. It saves the order and opens the receipt without a payment screen. Split payment is disabled.

- **Hold Order:** Serializes current cart state to local storage with a cashier note and clears the workspace.

- **Clear Cart:** Triggers an atomic reset of all line items, active holds, and applied vouchers.

# 3. User Journey & Interaction Flow (How the User Will Use It)

## Step 1: Cart Construction & Modification

1.  The cashier enters items into the cart via physical barcode scanning, tapping catalog tiles, or entering ad-hoc amounts on the keypad.

2.  The UI thread dispatches mutations to the in-memory cart store, recalculating the line item total, taxes, and applied promotions synchronously in integer minor units.

3.  To use booking credit, the cashier looks up the booking and adds it to the bill. It adds no line item. A bill can be held with its credit, for example as an open tab for one seat. For a seat paid at Rp 2.000.000:

| Line | Amount |
|----|----|
| Food and drinks | Rp 2.350.000 |
| Tax & Service 17.59% | Rp 413.365 |
| Booking credit | -Rp 2.000.000 |
| **To pay** | **Rp 763.365** |

## Step 2: Split-Tender Configuration

1.  The customer requests to split the balance across multiple payment methods (e.g., Loyalty Points, QRIS, and Credit Card).

2.  The cashier taps "Split Tender", deploying the orchestrator drawer.

3.  The cashier creates **Leg 1** (e.g., Loyalty Wallet) and allocates Rp 50.000. The remaining balance automatically adjusts.

4.  The cashier creates **Leg 2** (e.g., QRIS) and allocates Rp 100.000.

5.  The cashier creates **Leg 3** (e.g., EDC Card), auto-defaulting to the remaining Rp 150.000.

6.  The system verifies that the sum of legs matches the Grand Total down to the smallest currency unit.

## Step 3: Order Locking & Transition

1.  The cashier taps "Lock Order & Pay".

2.  The system triggers a single-flight lock:

    - The button UI enters a disabled loading state.

    - A monotonic UUIDv7 is minted as the order_id along with a distinct idempotency_key.

    - The complete, immutable order snapshot and structured double-entry journal intents are committed to the client-side Write-Ahead Log (WAL).

3.  The interface shifts context to Screen 03 (Payment Execution), passing the locked order payload to orchestrate physical captures.

# 4. Edge Cases Handled on This Screen

## Rounding Drift on Fees, Taxes, and Splits

All calculations are performed using 64-bit integers (int64) representing currency minor units (e.g., cents or Indonesian Rupiah). Intermediate tax calculations apply Banker’s Rounding (Half-Even Rounding):

\$\$\text{Round}(x) = \lfloor x + 0.5 \rfloor \quad \text{if } x - \lfloor x \rfloor \neq 0.5 \text{ else } 2 \cdot \lfloor x/2 + 0.5 \rfloor\$\$

When allocating split percentages or handling fractional tax distributions across split legs, the engine applies the Largest Remainder Method (Hare-Niemeyer). Any single-unit rounding drift (e.g., \$\pm 1\$ Rupiah/cent) is assigned to the final payment leg, ensuring the following invariant holds:

\$\$\sum\_{k=1}^{n} \text{LegAmount}\_k = \text{GrandTotal}\$\$

## Single-Column Balance Drift (Double-Entry Ledgers)

To eliminate balance reconciliation errors caused by blind balance adjustments (e.g., UPDATE accounts SET balance = balance - X), all financial impacts are structured as balanced double-entry accounting transactions. When points or store credit are used, the engine constructs a journal entry requiring debit and credit parity:

- **Debit:** Customer:Wallet:HoldAccount

- **Credit:** Merchant:Clearing:PendingSettlement

## Concurrent Balance Spend

When applying volatile tenders (such as customer store credit or loyalty points), there is a risk that the customer could spend the same balance simultaneously on another terminal or via their mobile application.

To prevent double spending:

1.  When adding a store-wallet or loyalty leg, the client requests a short-lived **Reservation Hold** against the balance server.

2.  The transaction uses optimistic concurrency control with an etag/version attribute and the unique idempotency_key.

3.  If a race condition occurs and the remote balance version has changed, the hold is rejected immediately with a visual error, preventing the cashier from proceeding to card execution with an invalid balance.

## Duplicate Retries & Double-Taps

To prevent network or UI race conditions from creating duplicate charges:

- The "Lock Order & Pay" CTA uses a synchronous execution guard that ignores inputs while a state transition is in flight.

- The state engine checks the local WAL to ensure no identical idempotency_key is pending before instantiating payment execution.

# 5. Limitations & Tradeoffs

- **Cart Immutability Under Active Hold:** Once a reservation hold is acquired or a partial payment leg is captured, the cart is locked against modifications (such as changing quantities or adding items). If the customer changes their mind, the cashier must cancel the payment sequence, which releases active holds and voids partial captures before modifying the order.

- **Network Requirement for Value Tenders:** Real-time optimistic locking for loyalty points and digital wallets requires an active network connection. In offline mode, volatile store-value tenders are disabled, limiting transactions to physical Cash and offline-whitelisted card options with merchant risk caps.

- **Financial Transparency vs. Visual Simplicity:** Explicitly showing taxes, rounding corrections, and MDR fees increases the information density of the cart. To keep the interface clean, these details are placed in an expandable financial breakdown drawer that defaults to a consolidated Grand Total during high-speed scanning.
