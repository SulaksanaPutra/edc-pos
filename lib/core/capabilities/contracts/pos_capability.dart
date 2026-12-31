import 'package:pos/domain/enums/access_mode.dart';

abstract interface class PosCapability {
  String get id;

  Set<AccessMode> get allowedAccessModes;
}
