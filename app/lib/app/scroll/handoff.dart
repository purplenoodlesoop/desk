import "dart:math";

import "package:flutter/physics.dart";

/// The glide after a paced trackpad drag. The content trails the finger by
/// [lag] pixels, closing it at `lag / settle` pixels a second, which is how
/// fast it moves at release. The glide keeps closing that lag at that speed
/// and blends into [glide] — the physics' own simulation, launched from where
/// the finger is with the finger's velocity — over the same [settle] time, so
/// neither position nor speed jumps at release. [ahead] starts the clock one
/// frame on, because the first tick of a new animation lands at time zero
/// and would otherwise leave the release frame standing still.
class Handoff extends Simulation {
  Handoff({
    required this.glide,
    required this.lag,
    required this.settle,
    required this.ahead,
  });

  final Simulation glide;
  final double lag;
  final double settle;
  final double ahead;

  static const _step = 0.0005;

  var _integrated = 0.0;
  var _at = 0.0;

  double _fade(double s) => exp(-s / settle);

  /// The part of the glide's travel the blend has held back by time [s]:
  /// the integral of `glide.dx · fade` from zero, stepped and kept, since
  /// ticks come in increasing time.
  double _heldBack(double s) {
    final end = min(s, settle * 12);
    if (end < _at) {
      _at = 0;
      _integrated = 0;
    }
    while (_at < end) {
      final next = min(_at + _step, end);
      final middle = (_at + next) / 2;
      _integrated += glide.dx(middle) * _fade(middle) * (next - _at);
      _at = next;
    }
    return _integrated;
  }

  @override
  double x(double time) {
    final s = time + ahead;
    return glide.x(s) - lag * _fade(s) - _heldBack(s);
  }

  @override
  double dx(double time) {
    final s = time + ahead;
    final fade = _fade(s);
    return glide.dx(s) * (1 - fade) + lag / settle * fade;
  }

  @override
  bool isDone(double time) {
    final s = time + ahead;
    return glide.isDone(s) && s > settle * 12;
  }
}

/// A glide that stays where it starts: the release had too little speed for
/// the physics to glide, so only the lag is closed.
class Still extends Simulation {
  Still(this.at);

  final double at;

  @override
  double x(double time) => at;

  @override
  double dx(double time) => 0;

  @override
  bool isDone(double time) => true;
}
