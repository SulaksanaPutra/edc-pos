import 'package:pos/domain/entities/reseller_sales_summary.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/domain/value_objects/result.dart';

abstract interface class ResellerAccountPort {
  Future<Result<ResellerSession>> signIn({required String resellerCode, required String pin});

  Future<Result<ResellerSalesSummary>> getSales(ResellerSession session);
}
