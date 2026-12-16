import "package:desk/app/scroll/pan_resampling.dart";
import "package:flutter/scheduler.dart";
import "package:flutter/widgets.dart";

/// Keeps frames coming for about a second after anything asks for one.
///
/// Flutter's macOS engine stops its display link on any tick that finds no
/// frame waiting, and the next request has to restart it; restarts take
/// 5–70 ms on the owner's MacBook, and while that is slow everything that
/// asks for frames intermittently stutters. Keeping the link running through
/// activity removes the restarts; at rest it stops as before.
mixin FrameKeepAlive on SchedulerBinding {
  static const ticks = 120;

  var _left = 0;
  var _own = false;

  @override
  void scheduleFrame() {
    if (!_own) {
      _left = ticks;
    }
    super.scheduleFrame();
  }

  @override
  void handleDrawFrame() {
    super.handleDrawFrame();
    if (_left > 0) {
      _left--;
      _own = true;
      scheduleFrame();
      _own = false;
    }
  }
}

class DeskBinding extends WidgetsFlutterBinding
    with PanResampling, FrameKeepAlive {}
