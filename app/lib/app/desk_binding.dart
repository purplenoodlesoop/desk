import "package:desk/app/scroll/pan_resampling.dart";
import "package:flutter/widgets.dart";

/// desk's binding: Flutter's widgets binding with trackpad pans resampled
/// once per frame.
class DeskBinding extends WidgetsFlutterBinding with PanResampling {}
