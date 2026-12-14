import "package:caffeine/caffeine.dart";
import "package:desk/app/app.dart";
import "package:desk/app/dev_snapshot.dart";
import "package:desk/app/frame_log.dart";
import "package:desk/app/frame_record.dart";
import "package:desk/app/scroll/pan_resampling.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

void main() {
  DeskBinding();
  FrameRecord.instance.start();
  PaintingBinding.instance.imageCache.maximumSizeBytes = 16 << 20;
  runApp(
    Caffeine(
      scopeFactory: (_) => Scope(),
      child: const FrameLog(child: DevSnapshot(child: DeskApp())),
    ),
  );
}
