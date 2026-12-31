import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/adapters/database/app_database.dart';
import 'package:pos/core/copy/strings/receipt_strings_en.dart';
import 'package:pos/core/di/hardware_profile.dart';
import 'package:pos/core/di/production_di_registrar.dart';
import 'package:pos/core/di/staging_di_registrar.dart';
import 'package:pos/core/time/fake_dual_clock.dart';
import 'package:pos/domain/entities/booking.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/enums/booking_status.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/receipt_offline/application/receipt_print_formatter.dart';
import 'package:pos/tenants/default/default_module.dart';

import 'support/store_money_fixtures.dart';

void main() {
  group('HardwareProfile', () {
    test('parses external and all-in-one EDC wire values', () {
      expect(HardwareProfile.fromString('external_edc'), HardwareProfile.externalEdc);
      expect(HardwareProfile.fromString('external'), HardwareProfile.externalEdc);
      expect(HardwareProfile.fromString('tablet'), HardwareProfile.externalEdc);
      expect(HardwareProfile.fromString(''), HardwareProfile.externalEdc);
      expect(HardwareProfile.fromString('unknown_value'), HardwareProfile.externalEdc);

      expect(HardwareProfile.fromString('all_in_one_edc'), HardwareProfile.allInOneEdc);
      expect(HardwareProfile.fromString('all-in-one'), HardwareProfile.allInOneEdc);
      expect(HardwareProfile.fromString('all_in_one'), HardwareProfile.allInOneEdc);
      expect(HardwareProfile.fromString('ALLINONE'), HardwareProfile.allInOneEdc);
      expect(HardwareProfile.fromString('edc'), HardwareProfile.allInOneEdc);
    });

    test('exposes 58mm width for all-in-one and 80mm width for external EDC', () {
      expect(HardwareProfile.allInOneEdc.isAllInOne, isTrue);
      expect(HardwareProfile.allInOneEdc.hasBuiltInPrinter, isTrue);
      expect(HardwareProfile.allInOneEdc.receiptWidthChars, ReceiptPrintFormatter.width58mm);

      expect(HardwareProfile.externalEdc.isAllInOne, isFalse);
      expect(HardwareProfile.externalEdc.hasBuiltInPrinter, isFalse);
      expect(HardwareProfile.externalEdc.receiptWidthChars, ReceiptPrintFormatter.width80mm);
    });

    test('registers selected HardwareProfile in production and staging DI', () async {
      final prodLocator = GetIt.asNewInstance();
      final prodDb = PosDatabase(NativeDatabase.memory());
      addTearDown(prodDb.close);
      await registerProductionDependencies(
        tenant: DefaultModule.instance,
        locator: prodLocator,
        databaseOverride: prodDb,
        clockOverride: FakeDualClock(initialServerSyncedMs: 1000),
        hardwareProfileOverride: HardwareProfile.allInOneEdc,
        deferInitialSync: true,
      );
      expect(prodLocator<HardwareProfile>(), HardwareProfile.allInOneEdc);

      final stagingLocator = GetIt.asNewInstance();
      final stagingDb = PosDatabase(NativeDatabase.memory());
      addTearDown(stagingDb.close);
      await registerStagingDependencies(
        tenant: DefaultModule.instance,
        locator: stagingLocator,
        databaseOverride: stagingDb,
        clockOverride: FakeDualClock(initialServerSyncedMs: 1000),
        hardwareProfileOverride: HardwareProfile.externalEdc,
        deferInitialSync: true,
      );
      expect(stagingLocator<HardwareProfile>(), HardwareProfile.externalEdc);
    });
  });

  test('split payment receipt lists every payment with its amount', () {
    final lines = ReceiptPrintFormatter.formatItemizedReceiptLines(
      strings: const ReceiptStringsEn(),
      orderId: 'ORD-1002',
      totalMinor: const Money(1405, usd),
      railLabel: 'Split Payment',
      printCountBeforeIncrement: 0,
      payments: const <ReceiptPayment>[
        (label: 'Cash', amount: Money(500, usd)),
        (label: 'EDC Card', amount: Money(905, usd)),
      ],
    );
    expect(lines, containsAllInOrder(<String>[r'Cash | $5.00', r'EDC Card | $9.05']));
  });

  group('ReceiptPrintFormatter width wrapping', () {
    test('wraps itemized receipt lines to 58mm (32 chars) width', () {
      final lines = ReceiptPrintFormatter.formatItemizedReceiptLines(
        strings: const ReceiptStringsEn(),
        orderId: 'ORD-1001',
        totalMinor: const Money(150000, idr),
        railLabel: 'EDC Card',
        printCountBeforeIncrement: 0,
        timestamp: DateTime(2026, 12, 29, 14, 30),
        lineWidth: ReceiptPrintFormatter.width58mm,
        order: const Order(
          tax: idrTax,
          id: 'ORD-1001',
          receiptNumber: '#ORD-1001',
          shiftId: 'SHIFT-1',
          operatorId: 'OP-1',
          subtotalMinor: Money(150000, idr),
          discountMode: DiscountMode.none,
          discountMinor: zeroIdr,
          netTaxableMinor: Money(150000, idr),
          taxMinor: zeroIdr,
          cashRoundingMinor: zeroIdr,
          mdrMinor: zeroIdr,
          totalMinor: Money(150000, idr),
          refundableRemainingMinor: Money(150000, idr),
          status: OrderStatus.paid,
          version: 1,
          createdAtServerMs: 1000,
          updatedAtServerMs: 1000,
        ),
        items: const <OrderLineItem>[
          OrderLineItem(
            id: 'L1',
            orderId: 'ORD-1001',
            sku: 'DOOR-VIP',
            name: 'Weekend Sunset Door Pass With Welcome Drink',
            unitPriceMinor: Money(150000, idr),
            quantity: 1,
            lineTotalMinor: Money(150000, idr),
          ),
        ],
      );

      expect(lines.contains('-' * 32), isTrue);
      for (final line in lines) {
        expect(line.length, lessThanOrEqualTo(32));
      }
    });

    test('wraps booking check-in lines to 80mm (48 chars) width', () {
      final lines = ReceiptPrintFormatter.formatBookingCheckInLines(
        strings: const ReceiptStringsEn(),
        booking: const Booking(
          bookingCode: 'BK-9001',
          guestName: 'Guest With A Very Long Reservation Party Name',
          totalAmountMinor: Money(500000, idr),
          paidAmountMinor: Money(250000, idr),
          remainingBalanceMinor: Money(250000, idr),
          status: BookingStatus.depositPaid,
          notes: 'VIP table check-in near main stage with complimentary welcome drink package',
        ),
        printCountBeforeIncrement: 0,
        timestamp: DateTime(2026, 12, 29, 19),
        lineWidth: ReceiptPrintFormatter.width80mm,
      );

      expect(lines.contains('-' * 48), isTrue);
      for (final line in lines) {
        expect(line.length, lessThanOrEqualTo(48));
      }
    });
  });
}
