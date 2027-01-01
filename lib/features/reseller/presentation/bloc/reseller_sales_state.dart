import 'package:equatable/equatable.dart';
import 'package:pos/domain/entities/reseller_sales_summary.dart';
import 'package:pos/domain/value_objects/notice.dart';

final class ResellerSalesState extends Equatable {
  const ResellerSalesState({this.summary, this.isLoading = false, this.errorNotice});

  final ResellerSalesSummary? summary;
  final bool isLoading;
  final Notice? errorNotice;

  @override
  List<Object?> get props => <Object?>[summary, isLoading, errorNotice];
}
