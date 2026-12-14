import "dart:convert";
import "dart:developer";
import "dart:io";
import "dart:ui" as ui;

import "package:desk/app/headless.dart";
import "package:flutter/foundation.dart";
import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/scheduler.dart";
import "package:flutter/services.dart";
import "package:material_ui/material_ui.dart";

class DevSnapshot extends StatefulWidget {
  const DevSnapshot({required this.child, super.key});

  final Widget child;

  @override
  State<DevSnapshot> createState() => _DevSnapshotState();
}

class _DevSnapshotState extends State<DevSnapshot> {
  final _boundary = GlobalKey();
  AppLifecycleListener? _foreground;

  @override
  void initState() {
    super.initState();
    if (kDebugMode) {
      registerExtension("ext.desk.snapshot", _snapshot);
      registerExtension("ext.desk.pan", _pan);
      registerExtension("ext.desk.pointer", _pointer);
    }
    if (Platform.environment.headless) {
      _stayResumed();
      _foreground = AppLifecycleListener(
        onStateChange: (state) {
          if (state != AppLifecycleState.resumed) {
            _stayResumed();
          }
        },
      );
    }
  }

  void _stayResumed() => ui.channelBuffers.push(
    SystemChannels.lifecycle.name,
    const StringCodec().encodeMessage(AppLifecycleState.resumed.toString()),
    (_) {},
  );

  @override
  void dispose() {
    _foreground?.dispose();
    super.dispose();
  }

  Future<ServiceExtensionResponse> _pan(
    String method,
    Map<String, String> parameters,
  ) async {
    final position = Offset(
      double.parse(parameters["x"] ?? "900"),
      double.parse(parameters["y"] ?? "500"),
    );
    final events = int.parse(parameters["events"] ?? "240");
    final binding = GestureBinding.instance;
    final clock = Stopwatch()..start();
    binding.handlePointerEvent(
      PointerPanZoomStartEvent(pointer: 77, device: 77, position: position),
    );
    final speed = double.tryParse(parameters["speed"] ?? "");
    var pan = 0.0;
    for (var i = 0; i < events; i++) {
      await Future<void>.delayed(Duration(milliseconds: i.isEven ? 4 : 12));
      final at = clock.elapsed;
      final next = speed == null
          ? pan + 1 + (i % 3)
          : (speed * at.inMicroseconds / 1e6).roundToDouble();
      binding.handlePointerEvent(
        PointerPanZoomUpdateEvent(
          pointer: 77,
          device: 77,
          position: position,
          pan: Offset(0, next),
          panDelta: Offset(0, next - pan),
          timeStamp: at,
        ),
      );
      pan = next;
    }
    binding.handlePointerEvent(
      PointerPanZoomEndEvent(pointer: 77, device: 77, position: position),
    );
    return ServiceExtensionResponse.result(jsonEncode({"events": events}));
  }

  Future<ServiceExtensionResponse> _pointer(
    String method,
    Map<String, String> parameters,
  ) async {
    final path = (parameters["path"] ?? "")
        .split(";")
        .where((point) => point.isNotEmpty)
        .map((point) => point.split(",").map(double.parse).toList())
        .map((xy) => Offset(xy[0], xy[1]))
        .toList();
    final buttons = parameters["button"] == "secondary"
        ? kSecondaryMouseButton
        : kPrimaryMouseButton;
    final binding = GestureBinding.instance;
    if (path.isEmpty) {
      return ServiceExtensionResponse.error(
        ServiceExtensionResponse.extensionError,
        "path=x,y;x,y;…",
      );
    }
    if (parameters["hover"] == "1") {
      for (final at in path) {
        binding.handlePointerEvent(
          PointerHoverEvent(
            kind: PointerDeviceKind.mouse,
            device: 79,
            position: at,
          ),
        );
        await Future<void>.delayed(const Duration(milliseconds: 16));
      }
      return ServiceExtensionResponse.result(jsonEncode({"hovered": true}));
    }
    if (parameters["phase"] == "up") {
      binding.handlePointerEvent(
        PointerUpEvent(pointer: 78, device: 78, position: path.last),
      );
      return ServiceExtensionResponse.result(jsonEncode({"released": true}));
    }
    if (parameters["phase"] != "move") {
      binding.handlePointerEvent(
        PointerDownEvent(
          pointer: 78,
          device: 78,
          position: path.first,
          buttons: buttons,
        ),
      );
    }
    for (final (index, at) in path.indexed.skip(1)) {
      await Future<void>.delayed(const Duration(milliseconds: 16));
      binding.handlePointerEvent(
        PointerMoveEvent(
          pointer: 78,
          device: 78,
          position: at,
          delta: at - path[index - 1],
          buttons: buttons,
        ),
      );
    }
    await Future<void>.delayed(const Duration(milliseconds: 16));
    if (parameters["phase"] case "full" || null) {
      binding.handlePointerEvent(
        PointerUpEvent(pointer: 78, device: 78, position: path.last),
      );
    }
    return ServiceExtensionResponse.result(jsonEncode({"points": path.length}));
  }

  Future<ServiceExtensionResponse> _snapshot(
    String method,
    Map<String, String> parameters,
  ) async {
    final path = parameters["path"] ?? "${Directory.systemTemp.path}/desk.png";
    final started = DateTime.now();
    SchedulerBinding.instance.scheduleWarmUpFrame();
    await Future<void>.delayed(const Duration(milliseconds: 60));
    final boundary = _boundary.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      return ServiceExtensionResponse.error(
        ServiceExtensionResponse.extensionError,
        "nothing rendered yet",
      );
    }
    final image = await boundary.toImage(pixelRatio: 2);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    if (png == null) {
      return ServiceExtensionResponse.error(
        ServiceExtensionResponse.extensionError,
        "no PNG",
      );
    }
    await File(path).writeAsBytes(png.buffer.asUint8List());
    return ServiceExtensionResponse.result(
      jsonEncode({
        "path": path,
        "ms": DateTime.now().difference(started).inMilliseconds,
      }),
    );
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(key: _boundary, child: widget.child);
}
