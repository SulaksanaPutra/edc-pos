# ADR-0006: Reseller Orders Without a Cashier Shift

- **Status:** Accepted
- **Date:** 2027-01-01

## Context

Every order used to belong to a cashier shift. A reseller never opens a shift, but `DB-02` still requires the order and payment to be saved on the device before the charge is sent.

## Decision

An order belongs to **either** a shift or a reseller:

- `orders.shift_id` is optional, and `orders.reseller_id` points to the reseller in `operators`.
- A database `CHECK` requires exactly one of the two. `Order` asserts the same rule, and `Order.fromJson` refuses anything else.
- Shift sales, held orders, and End of Day totals are read by shift, so reseller orders are never in them. An unfinished reseller payment does not stop the store from closing its day.
- Unfinished payments are still checked for the whole device after a restart, so reseller payments use the same recovery as cashier payments.

Schema version 3 rebuilds `orders` and keeps the existing rows.

## Alternative Not Chosen

A separate reseller session, like a shift without cash. It would record each sign-in, but it adds a second kind of session that every shift query would have to filter out.
