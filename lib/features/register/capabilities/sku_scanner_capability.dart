import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:pos/core/capabilities/context/register_capability_context.dart';
import 'package:pos/core/capabilities/contracts/register_search_action_capability.dart';
import 'package:pos/domain/enums/access_mode.dart';
import 'package:pos/features/register/presentation/bloc/cart_bloc.dart';
import 'package:pos/features/register/presentation/bloc/catalog_bloc.dart';
import 'package:pos/features/register/presentation/widgets/sku_scanner_modal.dart';

final class SkuScannerCapability implements RegisterSearchActionCapability {
  const SkuScannerCapability();

  @override
  String get id => 'sku_scanner';

  @override
  Set<AccessMode> get allowedAccessModes => const <AccessMode>{
    AccessMode.cashierAdmin,
    AccessMode.selfCheckout,
    AccessMode.reseller,
  };

  @override
  bool isVisible(RegisterCapabilityContext context) => true;

  @override
  void onTrigger(BuildContext buildContext, RegisterCapabilityContext capabilityContext) {
    unawaited(
      SkuScannerModal.show(
        context: buildContext,
        catalogBloc: buildContext.read<CatalogBloc>(),
        cartBloc: buildContext.read<CartBloc>(),
      ),
    );
  }
}
