import 'package:flutter/material.dart';
import 'package:pos/core/copy/strings/pos_strings.dart';
import 'package:pos/core/routing/hosts/app_route_coordinator.dart';
import 'package:pos/core/ui/overlays/pos_language_picker.dart';
import 'package:pos/core/ui/overlays/pos_toast.dart';

Future<void> showLanguagePicker(BuildContext context, AppRouteCoordinator coordinator) async {
  final picked = await PosLanguagePicker.show(context, selected: coordinator.language);
  if (picked == null) {
    return;
  }
  final wasSaved = await coordinator.selectLanguage(picked);
  if (!wasSaved && context.mounted) {
    PosToast.show(
      context,
      message: PosStrings.forLanguage(picked).common.languageNotSaved,
      tone: PosToastTone.warning,
    );
  }
}
