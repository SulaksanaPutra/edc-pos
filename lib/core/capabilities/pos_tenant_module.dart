import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:pos/core/capabilities/pos_capability.dart';
import 'package:pos/core/capabilities/pos_tenant_profile.dart';

abstract interface class PosTenantModule {
  PosTenantProfile get profile;

  List<PosCapability> registerCapabilities({required GetIt locator, Dio? bffDio});
}
