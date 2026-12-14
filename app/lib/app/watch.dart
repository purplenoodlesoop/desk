import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

abstract class Watch<T, R> extends StatefulWidget {
  const Watch({super.key});

  Store<T> get store;

  R pick(T value);

  bool same(R before, R after) => identical(before, after) || before == after;

  Widget show(BuildContext context, R value);

  @override
  State<Watch<T, R>> createState() => _WatchState<T, R>();
}

class _WatchState<T, R> extends State<Watch<T, R>> {
  StreamSubscription<T>? _subscription;
  (R,)? _value;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_subscription == null) {
      final scope = Caffeine.of(context);
      _value = (widget.pick(scope.read(widget.store)),);
      _subscription = scope.stream(widget.store).listen(_changed);
    }
  }

  @override
  void didUpdateWidget(Watch<T, R> oldWidget) {
    super.didUpdateWidget(oldWidget);
    _value = (widget.pick(Caffeine.of(context).read(widget.store)),);
  }

  void _changed(T value) {
    final next = widget.pick(value);
    final now = _value;
    if (!mounted || (now != null && widget.same(now.$1, next))) {
      return;
    }
    setState(() => _value = (next,));
  }

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final value =
        _value ?? (widget.pick(Caffeine.of(context).read(widget.store)),);
    return widget.show(context, value.$1);
  }
}
