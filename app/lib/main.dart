import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/app/app.dart";
import "package:desk/app/desk_binding.dart";
import "package:desk/app/dev_snapshot.dart";
import "package:desk/claude/model/image_source.dart";
import "package:desk/keyboard/model/key_hints.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/device_key.dart";
import "package:desk/phone/phone_scope.dart";
import "package:desk/phone/widget/phone_app.dart";
import "package:desk/update/store/updating.dart";
import "package:desk/watch/watch.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";
import "package:molt/molt.dart";

/// Runs in the service that watches the machines on a phone (Watch.kt).
@pragma("vm:entry-point")
Future<void> watch() => const Watch().begin();

@pragma("vm:entry-point")
void updateUnseen() => installUnseen({updateSource});

void main() {
  // The one place the form is chosen: a Mac runs beside its own deskd, the
  // phone reaches every machine over island.
  final phone = Platform.isAndroid;
  phone ? DeskBinding() : MacBinding();
  PaintingBinding.instance.imageCache.maximumSizeBytes = 16 << 20;
  if (phone) {
    KeyHints.hide();
    ImageSource.usePhonePicker();
  }
  runApp(
    Caffeine(
      scopeFactory: (_) {
        final scope = Scope(
          overrides: {
            if (phone)
              ...phoneOverrides
            else
              deviceKey.overrideWith(
                deviceKeyIn(() async => Directory(Desk.home)),
              ),
            if (updatesItself) ...updates,
          },
        );
        if (updatesItself) {
          scope
            ..read(tapped)
            ..read(update);
        }
        return scope;
      },
      child: phone ? const PhoneApp() : const DevSnapshot(child: DeskApp()),
    ),
  );
}
