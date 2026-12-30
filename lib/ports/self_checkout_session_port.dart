import 'package:pos/domain/entities/catalog_item.dart';
import 'package:pos/domain/entities/self_checkout_session.dart';
import 'package:pos/domain/value_objects/result.dart';

abstract interface class SelfCheckoutSessionPort {
  Future<Result<SelfCheckoutSession>> startSession({required String terminalId});

  Future<Result<CatalogItem>> scanItem({required String sessionId, required String barcode});

  Future<Result<SelfCheckoutSession>> requestAssistance({
    required String sessionId,
    required String reason,
  });

  Future<Result<SelfCheckoutSession>> resolveAssistance({
    required String sessionId,
    required String supervisorId,
  });

  Future<Result<SelfCheckoutSession>> completeSession({required String sessionId, String? orderId});
}
