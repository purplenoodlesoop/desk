import "package:caffeine/caffeine.dart";
import "package:desk/app/app.dart";
import "package:desk/app/desk_binding.dart";
import "package:desk/app/dev_snapshot.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

void main() {
  DeskBinding();
  PaintingBinding.instance.imageCache.maximumSizeBytes = 16 << 20;
  runApp(
    Caffeine(
      scopeFactory: (_) => Scope(),
      child: const DevSnapshot(child: DeskApp()),
    ),
  );
}
