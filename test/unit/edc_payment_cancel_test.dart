import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pos/adapters/edc/hal_exceptions.dart';
import 'package:pos/adapters/edc/remote_http_edc_adapter.dart';
import 'package:pos/core/time/dual_clock.dart';
import 'package:pos/domain/entities/order.dart';
import 'package:pos/domain/entities/order_line_item.dart';
import 'package:pos/domain/entities/payment_leg.dart';
import 'package:pos/domain/enums/discount_mode.dart';
import 'package:pos/domain/enums/order_status.dart';
import 'package:pos/domain/enums/payment_leg_state.dart';
import 'package:pos/domain/enums/tender_type.dart';
import 'package:pos/domain/value_objects/money.dart';
import 'package:pos/features/payment_execution/application/edc_cancel_status.dart';
import 'package:pos/features/payment_execution/application/saved_payment.dart';
import 'package:pos/features/payment_execution/presentation/bloc/edc_payment_execution_bloc.dart';
import 'package:pos/ports/edc_driver_port.dart';
import 'package:pos/ports/wal_repository_port.dart';

import 'support/store_money_fixtures.dart';

final class _FixedClock implements DualClock {
  @override
  int get monotonicMs => 50000;
  @override
  int get serverSyncedMs => 1735000000000;
  @override
  int get clockDriftMs => 0;
  @override
  void syncServerTime(int serverEpochMs) {}
}

final class _FakeEdc extends Fake implements EdcDriverPort {
  final StreamController<EdcFrame> frames = StreamController<EdcFrame>();
  int cancelCount = 0;
  bool failsToCancel = false;
  int startCount = 0;

  void send(EdcTerminalPhase phase, {String? approvalCode}) =>
      frames.add(EdcFrame(phase: phase, sanitizedMessage: phase.name, approvalCode: approvalCode));

  @override
  Stream<EdcFrame> startSale({required String idempotencyKey, required Money amountMinor}) {
    startCount++;
    return frames.stream;
  }

  @override
  Future<void> cancelActiveSale() async {
    cancelCount++;
    if (failsToCancel) {
      throw HalException(code: HalErrorCode.disconnected, message: 'offline');
    }
  }
}

final class _FakeWal extends Fake implements WalRepositoryPort {
  final List<PaymentLeg> saved = <PaymentLeg>[];
  final List<PaymentLeg> updated = <PaymentLeg>[];
  bool failsToSave = false;
  Completer<void>? saveGate;

  @override
  Future<void> commitOrderAndLegs({
    required Order order,
    required List<OrderLineItem> lineItems,
    required List<PaymentLeg> legs,
  }) async {
    await saveGate?.future;
    if (failsToSave) {
      throw StateError('disk full');
    }
    saved.addAll(legs);
  }

  @override
  Future<void> updatePaymentLeg(PaymentLeg leg) async => updated.add(leg);
}

Future<SavedPayment> _payment(String idempotencyKey) async => SavedPayment(
  lineItems: const <OrderLineItem>[],
  order: const Order(
    id: 'ord-1',
    receiptNumber: '#ord-1',
    shiftId: 'shift-1',
    operatorId: 'op-1',
    subtotalMinor: Money(133200, idr),
    discountMode: DiscountMode.none,
    discountMinor: zeroIdr,
    netTaxableMinor: Money(133200, idr),
    tax: idrTax,
    taxMinor: zeroIdr,
    cashRoundingMinor: zeroIdr,
    mdrMinor: zeroIdr,
    totalMinor: Money(133200, idr),
    refundableRemainingMinor: Money(133200, idr),
    status: OrderStatus.locked,
    version: 1,
    createdAtServerMs: 1735000000000,
    updatedAtServerMs: 1735000000000,
  ),
  leg: PaymentLeg(
    id: 'leg-1',
    orderId: 'ord-1',
    legIndex: 1,
    idempotencyKey: idempotencyKey,
    tenderType: TenderType.edcCard,
    amountMinor: const Money(133200, idr),
    fsmState: PaymentLegState.inFlight,
    fsmRank: PaymentLegState.inFlight.rank,
    serverEventSeq: 0,
    createdAtServerMs: 1735000000000,
    updatedAtServerMs: 1735000000000,
  ),
);

EdcPaymentExecutionBloc _bloc(EdcDriverPort driver, {Duration? cancelTimeout, _FakeWal? wal}) =>
    EdcPaymentExecutionBloc(
      edcDriver: driver,
      walRepository: wal ?? _FakeWal(),
      buildPayment: _payment,
      clock: _FixedClock(),
      amountMinor: const Money(133200, idr),
      cancelTimeout: cancelTimeout ?? const Duration(seconds: 5),
    );

Future<EdcPaymentExecutionState> _until(EdcPaymentExecutionBloc bloc, EdcCancelStatus status) =>
    bloc.stream.firstWhere((state) => state.cancelStatus == status);

void main() {
  group('EdcPaymentExecutionBloc cancel', () {
    late _FakeEdc edc;
    late _FakeWal wal;
    late EdcPaymentExecutionBloc bloc;

    Future<void> startWaiting() async {
      bloc.add(const EdcPaymentExecutionSaleStarted());
      await pumpEventQueue();
      edc.send(EdcTerminalPhase.waitingForCard);
      await pumpEventQueue();
    }

    setUp(() {
      edc = _FakeEdc();
      wal = _FakeWal();
      bloc = _bloc(edc, wal: wal);
    });

    tearDown(() async => bloc.close());

    test('waits for the terminal to confirm before it is cancelled', () async {
      await startWaiting();
      bloc.add(const EdcPaymentExecutionSaleCancelled());
      await pumpEventQueue();
      expect(edc.cancelCount, 1);
      expect(bloc.state.cancelStatus, EdcCancelStatus.cancelling);

      edc.send(EdcTerminalPhase.declined);
      await pumpEventQueue();
      expect(bloc.state.cancelStatus, EdcCancelStatus.cancelled);
      expect(bloc.state.isApproved, isFalse);
      expect(wal.updated.single.fsmState, PaymentLegState.failed);
    });

    test('does not charge when the payment cannot be saved, and can try again', () async {
      wal.failsToSave = true;
      bloc.add(const EdcPaymentExecutionSaleStarted());
      await pumpEventQueue();
      expect(edc.startCount, 0);
      expect(bloc.state.isSaveFailed, isTrue);

      wal.failsToSave = false;
      bloc.add(EdcPaymentExecutionSaleStarted(reuseIdempotencyKey: bloc.state.idempotencyKey));
      await pumpEventQueue();
      expect(edc.startCount, 1);
      expect(bloc.state.isSaveFailed, isFalse);
      expect(wal.saved, hasLength(1));
    });

    test('a second start while the terminal is busy is ignored', () async {
      bloc
        ..add(const EdcPaymentExecutionSaleStarted())
        ..add(const EdcPaymentExecutionSaleStarted());
      await pumpEventQueue();
      edc.send(EdcTerminalPhase.waitingForCard);
      await pumpEventQueue();
      bloc.add(const EdcPaymentExecutionSaleStarted());
      await pumpEventQueue();
      expect(edc.startCount, 1);
      expect(wal.saved, hasLength(1));
    });

    test('a retry after a decline keeps the same saved payment', () async {
      await startWaiting();
      edc.send(EdcTerminalPhase.declined);
      await pumpEventQueue();
      expect(wal.updated, isEmpty);
      expect(wal.saved.single.idempotencyKey, bloc.state.idempotencyKey);
      expect(bloc.state.savedPayment?.leg, wal.saved.single);
    });

    test('a payment left while it is being saved is never charged', () async {
      wal.saveGate = Completer<void>();
      bloc.add(const EdcPaymentExecutionSaleStarted());
      await pumpEventQueue();
      bloc.add(const EdcPaymentExecutionSaleCancelled());
      await pumpEventQueue();
      wal.saveGate!.complete();
      await pumpEventQueue();
      expect(edc.startCount, 0);
      expect(wal.updated.single.fsmState, PaymentLegState.failed);
    });

    test('keeps an approval that arrives after the cancel', () async {
      await startWaiting();
      bloc.add(const EdcPaymentExecutionSaleCancelled());
      await pumpEventQueue();
      edc.send(EdcTerminalPhase.approved, approvalCode: '667382');
      await pumpEventQueue();
      expect(bloc.state.cancelStatus, EdcCancelStatus.charged);
      expect(bloc.state.approvedFrame?.approvalCode, '667382');
    });

    test('says so when the cancel cannot be sent, and can try again', () async {
      await startWaiting();
      edc.failsToCancel = true;
      bloc.add(const EdcPaymentExecutionSaleCancelled());
      await pumpEventQueue();
      expect(bloc.state.cancelStatus, EdcCancelStatus.unconfirmed);

      edc.failsToCancel = false;
      bloc.add(const EdcPaymentExecutionSaleCancelled());
      await pumpEventQueue();
      expect(edc.cancelCount, 2);
      edc.send(EdcTerminalPhase.declined);
      await pumpEventQueue();
      expect(bloc.state.cancelStatus, EdcCancelStatus.cancelled);
    });

    test('says so when the terminal drops out during the cancel', () async {
      await startWaiting();
      bloc.add(const EdcPaymentExecutionSaleCancelled());
      await pumpEventQueue();
      edc.send(EdcTerminalPhase.disconnected);
      await pumpEventQueue();
      expect(bloc.state.cancelStatus, EdcCancelStatus.unconfirmed);
    });

    test('says so when the terminal never answers, and still accepts a late approval', () async {
      await bloc.close();
      bloc = _bloc(edc, wal: wal, cancelTimeout: const Duration(milliseconds: 20));
      await startWaiting();
      bloc.add(const EdcPaymentExecutionSaleCancelled());
      await _until(bloc, EdcCancelStatus.unconfirmed);
      expect(wal.updated, isEmpty);
      edc.send(EdcTerminalPhase.approved);
      await pumpEventQueue();
      expect(bloc.state.cancelStatus, EdcCancelStatus.charged);
    });

    test('leaves at once when the terminal already declined', () async {
      await startWaiting();
      edc.send(EdcTerminalPhase.declined);
      await pumpEventQueue();
      bloc.add(const EdcPaymentExecutionSaleCancelled());
      await pumpEventQueue();
      expect(edc.cancelCount, 0);
      expect(bloc.state.cancelStatus, EdcCancelStatus.cancelled);
    });

    test('closing the payment while the terminal waits also cancels the sale', () async {
      await startWaiting();
      await bloc.close();
      expect(edc.cancelCount, 1);
    });
  });

  group('RemoteHttpEdcAdapter with a silent terminal', () {
    late HttpServer server;
    late HttpResponse saleResponse;
    late Completer<void> cancelReceived;
    late RemoteHttpEdcAdapter adapter;
    late HttpOverrides? previousOverrides;

    setUp(() async {
      previousOverrides = HttpOverrides.current;
      HttpOverrides.global = null;
      cancelReceived = Completer<void>();
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
        ..listen((request) async {
          if (request.uri.path.endsWith('/stream')) {
            request.response.headers.contentType = ContentType('text', 'event-stream');
            saleResponse = request.response
              ..bufferOutput = false
              ..write('data: ${jsonEncode(<String, String>{'phase': 'WAITING_FOR_CARD'})}\n\n');
            return;
          }
          cancelReceived.complete();
          saleResponse.write('data: ${jsonEncode(<String, String>{'phase': 'DECLINED'})}\n\n');
          await saleResponse.close();
          await request.response.close();
        });
      adapter = RemoteHttpEdcAdapter(
        dio: Dio(BaseOptions(baseUrl: 'http://127.0.0.1:${server.port}')),
        storeSettings: const FixedStoreSettings(),
      );
    });

    tearDown(() async {
      await adapter.dispose();
      await server.close(force: true);
      HttpOverrides.global = previousOverrides;
    });

    test('the cancel reaches it at once and is confirmed', () async {
      final bloc = _bloc(adapter)..add(const EdcPaymentExecutionSaleStarted());
      await Future<void>.delayed(const Duration(milliseconds: 200));
      bloc.add(const EdcPaymentExecutionSaleCancelled());
      await cancelReceived.future.timeout(const Duration(seconds: 1));
      if (bloc.state.cancelStatus != EdcCancelStatus.cancelled) {
        await _until(bloc, EdcCancelStatus.cancelled).timeout(const Duration(seconds: 1));
      }
      await bloc.close();
    });

    test('it can be left without waiting for its next message', () async {
      final waiting = Completer<void>();
      final subscription = adapter
          .startSale(idempotencyKey: 'key-1', amountMinor: const Money(133200, idr))
          .listen((_) => waiting.complete());
      await waiting.future;
      await subscription.cancel().timeout(const Duration(seconds: 1));
    });

    test('a cancel that cannot be sent is reported', () async {
      await server.close(force: true);
      await expectLater(adapter.cancelActiveSale(), throwsA(isA<HalException>()));
    });
  });
}
