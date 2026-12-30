import "package:desk/app/calm_frames.dart";
import "package:desk/app/scroll/pan_resampling.dart";
import "package:flutter/widgets.dart";

/// desk's binding: Flutter's widgets binding with trackpad pans resampled
/// once per frame.
class DeskBinding extends WidgetsFlutterBinding with PanResampling {}

/// The same on a Mac, where many tabs are in one window and work at a time.
class MacBinding extends DeskBinding with CalmFrames {}
