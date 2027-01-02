# EDC POS

A point-of-sale app for all-in-one EDC devices and tablets. An all-in-one EDC is a
handheld Android card terminal with its own screen, card reader, and receipt printer,
such as the PAX A920 or Sunmi V2s. Customers can check out by themselves, staff can run
the register, take payments, and close the day, and resellers can sell the store's
bookings for a commission. Built with Flutter.

[![Demo: a reseller sells a booking, the customer checks in with a coupon and pays by card, then the same app runs as a salon and as a pool club](docs/media/edc-pos-demo.webp)](docs/media/edc-pos-demo.mp4)

**[Watch the demo video](docs/media/edc-pos-demo.mp4)** (2:34, no sound), recorded on
a tablet. It follows one booking: a reseller sells it and takes part of the payment,
then the customer checks in at the store, uses a coupon, and pays the rest by card. It
ends with the same codebase running as a salon, and as a pool club where the order
appears on a table. The phone, card terminal, printer, and
bank in the video are simulated. Waiting time is cut, and some steps are sped up.

## What it does

**For customers**

- Scan a QR code to load a booking, with the paid deposit already taken off
- Scan a QR code to apply a coupon
- Pay by card, QRIS, or virtual account
- Get a printed or digital receipt

**For staff**

- Take cash, or split one order across several payments
- Use a prepaid booking as credit on the bill, and close the bill when nothing is left to pay
- Hold an order and finish it later
- Open a shift, and void or refund a sale with supervisor approval
- Compare register, card terminal, and bank totals at the end of the day

**For resellers** (coffee shop only)

- Sign in with a reseller code and PIN, without opening a shift
- Book a date and time for a customer. The store's booking hours come from the
  backend, and times that have passed are hidden
- Take full payment, any part of it, or nothing until check-in
- See today's sales, and the commission for each one, in My Sales

| Register | End of Day |
| --- | --- |
| ![Cashier register with a basket and total](tools/screenshots/landscape/default/register/catalog/register_default.png) | ![End of Day screen showing totals that do not match](tools/screenshots/landscape/default/supervisor/end_of_day/supervisor_eod_variance.png) |

| Reseller booking | My Sales |
| --- | --- |
| ![Reseller booking form with part of the price paid now](tools/screenshots/landscape/default/reseller/booking_form/reseller_booking_form_part.png) | ![My Sales screen with the commission for each sale](tools/screenshots/landscape/default/reseller/my_sales/my_sales_default.png) |

## Devices

The same app and features run on both. The layout follows the screen width.

| Device | Layout | Card reader and printer |
| --- | --- | --- |
| All-in-one EDC | Portrait, one column | Built into the device |
| Tablet | Landscape, with the basket beside the products | Separate devices, connected to the tablet |

On an all-in-one EDC:

| Register | Card payment | Receipt |
| --- | --- | --- |
| ![Register on a handheld EDC screen](tools/screenshots/portrait/default/register/catalog/register_mobile_default.png) | ![Waiting for a card on a handheld EDC screen](tools/screenshots/portrait/default/payment/edc_card/edc_card_waiting.png) | ![Payment confirmed on a handheld EDC screen](tools/screenshots/portrait/default/receipt/confirmed/receipt_confirmed_default.png) |

The screens are ready for both, but real card readers and printers are not connected
yet. See [Production build](#production-build).

## What makes it interesting

- **Payments survive failures.** Every card or gateway charge is saved on the
  device before it is sent. After a power loss, the app finds the unfinished
  payment and settles it. Tapping twice charges once.
- **19 failure scenarios have tests**, including power loss mid-payment, late QR
  payments, and an unplugged card terminal. See [`test/integration/`](test/integration).
- **One codebase, many stores.** Each store has its own look, wording, and
  features. Currency, tax, rounding, and booking hours come from the backend, never from
  the code.
- **Exact money.** Amounts are whole numbers in the smallest unit and always carry
  their currency. The ledger is hash-chained so changes can be detected.
- **Rules are checked by scripts.** Architecture, money, security, and design rules
  run on every pull request. See [AGENTS.md](AGENTS.md).
- **English and Indonesian**, switchable in the app.

## Stores

Each build serves one store, chosen with `TENANT_ID`.

| `TENANT_ID` | Store | Currency | Tax |
| --- | --- | --- | --- |
| `default` | Dummy Store (coffee shop) | USD | Sales tax 8.25% |
| `lumina` | Lumina Salon & Spa | IDR | PPN (VAT) 11% |
| `senja` | Kolam Senja (pool and day club) | IDR | Tax & Service 17.59% |

These values come from the mock backend in
[`tools/mockoon/bff_mockoon.json`](tools/mockoon/bff_mockoon.json). To change the
booking hours, edit `bookingHours` there. Times are in minutes after midnight, so
`480` is 08:00 and `1440` is 00:00.

Kolam Senja has a dark look and shows the order as dishes on a table. Tap a dish to
change how many or remove it. Phones show the normal list. The table, its pictures, and
their sizes come from the mock backend, with the images in
[`tools/mockoon/assets/senja/`](tools/mockoon/assets/senja).

![Kolam Senja register with the order shown on a table](docs/media/kolam-senja-register.png)

## Run it locally

You need:

- Flutter 3.35.x (Dart 3.9.2 or later)
- Node.js, for the mock backend and the device simulator
- An Android emulator or iOS simulator

```bash
flutter pub get
```

```bash
cp .env.example .env.local
```

```bash
./tools/run.sh staging
```

This starts the mock backend on port 3001, the device simulator on port 3002, and
then the app. Open <http://localhost:3002> to use the simulated card terminal, QR
payment phone, receipt printer, and the booking and coupon phones.

To try the reseller side, hold down the welcome text for a second, enter the
supervisor PIN `123456`, choose **Continue as Reseller**, and sign in with code `RS-001` and
PIN `123456`. These only work with the mock backend.

To run the salon or the day club, set `TENANT_ID=lumina` or `TENANT_ID=senja` in
`.env.local` and start it again.

Other useful commands:

| Command | What it does |
| --- | --- |
| `./tools/run.sh` | Opens a menu with every option |
| `./tools/run.sh simulator` | Starts the mock backend and device simulator only |
| `./tools/run.sh restart-all` | Restarts both |
| `./tools/run.sh staging-no-chaos` | Runs the app without the failure-testing screen |
| `./tools/run.sh demo` | Plays the end-to-end tests slowly, hands-free |

## Production build

```bash
flutter build apk --release -t lib/main_production.dart --dart-define=TENANT_ID=default --dart-define=BFF_BASE_URL=https://your-backend.example --dart-define=ENABLE_CHAOS=false
```

The production build uses an encrypted database (SQLCipher) and leaves out the
failure-testing screen and all simulated devices.

> **Not ready for real payments yet.** The Android card terminal and receipt
> printer connections are placeholders that report "not configured". A real device
> needs its vendor SDK added in
> [`android/app/src/main/kotlin/com/pos/mpos/bridge/`](android/app/src/main/kotlin/com/pos/mpos/bridge).
> iOS has no hardware connection.

## How it is built

The business rules are plain Dart and know nothing about Flutter, the database, or
the network. They talk to the outside through ports, and adapters do the real work.
That is why simulated devices can be swapped for real ones.

```mermaid
flowchart LR
  UI["Screens and BLoCs<br/>lib/features"] --> Domain["Business rules<br/>lib/domain"]
  UI --> Ports["Ports<br/>lib/ports"]
  Adapters["Adapters<br/>lib/adapters"] -. implement .-> Ports
  Adapters --> Outside["Database, backend,<br/>card terminal, printer"]
  Tenants["Stores<br/>lib/tenants"] -. customize .-> UI
```

| Folder | Contents |
| --- | --- |
| `lib/domain/` | Money, pricing, payment states, and the ledger |
| `lib/ports/` | Interfaces to the outside world |
| `lib/adapters/` | Database, card terminal, payment gateway, printer, and security |
| `lib/features/` | Shift start, register, payment, receipt, reseller, supervisor, and failure testing |
| `lib/tenants/` | What each store changes |
| `lib/core/` | Dependency setup, routes, design tokens, text, and shared UI |
| `tools/` | Run script, mock backend, device simulator, and screenshots |
| `verifications/` | The automated rule checks |

Main libraries: `flutter_bloc`, `drift` with SQLCipher, `go_router`, `get_it`, and
`dio`.

## Tests and checks

```bash
flutter analyze
```

```bash
flutter test
```

```bash
dart run verifications/tier1/run_tier1_local.dart --strict
```

| Check | Command |
| --- | --- |
| Full rule check, also run on every pull request | `./tools/run.sh tier1-strict` |
| Screens match the approved images | `./tools/run.sh golden` |
| Failure scenarios | `dart run verifications/tier3/run_chaos_scenarios.dart` |
| End-to-end tests on a device | `./tools/run.sh e2e` |

Run this once after cloning, so `git push` runs the full rule check first:

```bash
./tools/run.sh install-hooks
```

## More documentation

- [System design](docs/specs/00%20-%20POS%20Master%20Architecture%20%26%20System%20Spec.md)
- [Architecture decisions](docs/adr)
- [Domain model](docs/domain-model.md) and [screen contracts](docs/ui-contract.md)
- [Glossary](docs/glossary.md)
- [Rules for contributors and AI agents](AGENTS.md)
