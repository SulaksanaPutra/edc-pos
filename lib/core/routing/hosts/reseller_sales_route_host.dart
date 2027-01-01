import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:pos/core/routing/hosts/reseller_booking_helper.dart';
import 'package:pos/core/routing/routes.dart';
import 'package:pos/domain/entities/reseller_session.dart';
import 'package:pos/features/reseller/presentation/bloc/reseller_sales_bloc.dart';
import 'package:pos/features/reseller/presentation/screens/reseller_sales_screen.dart';
import 'package:pos/ports/reseller_account_port.dart';

class ResellerSalesRouteHost extends StatefulWidget {
  const ResellerSalesRouteHost({required this.locator, required this.session, super.key});

  final GetIt locator;
  final ResellerSession session;

  @override
  State<ResellerSalesRouteHost> createState() => _ResellerSalesRouteHostState();
}

class _ResellerSalesRouteHostState extends State<ResellerSalesRouteHost> {
  late final ResellerSalesBloc _bloc;

  @override
  void initState() {
    super.initState();
    _bloc = ResellerSalesBloc(
      accountPort: widget.locator<ResellerAccountPort>(),
      session: widget.session,
    );
    unawaited(_refresh());
  }

  @override
  void dispose() {
    unawaited(_bloc.close());
    super.dispose();
  }

  Future<void> _refresh() async {
    await createMissingResellerBookings(widget.locator);
    if (!_bloc.isClosed) {
      _bloc.add(const ResellerSalesRequested());
    }
  }

  @override
  Widget build(BuildContext context) => BlocBuilder<ResellerSalesBloc, ResellerSalesState>(
    bloc: _bloc,
    builder: (context, state) => ResellerSalesScreen(
      state: state,
      onRefresh: () => unawaited(_refresh()),
      onBackToRegister: () => context.go(Routes.register),
    ),
  );
}
