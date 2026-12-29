import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/store/machines.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/widgets.dart";

/// The messages being written, on every machine.
final _writing = Store<IList<Composer>>.accum((ctx) {
  final elsewhere = <StreamSubscription<Object?>>[];
  void forget() {
    for (final one in elsewhere) {
      unawaited(one.cancel());
    }
    elsewhere.clear();
  }

  IList<Composer> now() => [
    if (ctx.read(localMachine)) ctx.read(composers),
    for (final machine in ctx.read(machines))
      if (machine case Remote(:final scope)) scope.read(composers),
  ].expand((all) => all.values).toIList();

  void follow() {
    forget();
    for (final machine in ctx.read(machines)) {
      if (machine case Remote(:final scope)) {
        elsewhere.add(scope.stream(composers).listen((_) => _moved(ctx)));
      }
    }
  }

  ctx
    ..on(composers).run((_) => _moved(ctx))
    ..on(localMachine).run((_) => _moved(ctx))
    ..on(machines).run((_) {
      follow();
      _moved(ctx);
    })
    ..on(_moved).set((_) => now())
    ..on(ctx.dispose).run((_) => forget());
  follow();
  return now();
});

final _moved = Event<void>();

/// A message that is written and not sent, on any machine.
final unsentMessage = Store<bool>.accum((ctx) {
  final typed = _Watched(() => _looked(ctx));
  bool now() => ctx
      .read(_writing)
      .any((one) => one.field.text.isNotEmpty || one.images.isNotEmpty);
  void follow() => typed.follow(ctx.read(_writing).map((one) => one.field));

  ctx
    ..on(_writing).set((_) {
      follow();
      return now();
    })
    ..on(_looked).set((_) => now())
    ..on(ctx.dispose).run((_) => typed.follow(const []));
  follow();
  return now();
});

/// Text in a field that is no message's. deskd keeps what is typed into a
/// message, but nobody keeps this.
final halfTyped = Store<bool>.accum((ctx) {
  final typed = _Watched(() => _looked(ctx));
  TextEditingController? field() {
    final focus = FocusManager.instance.primaryFocus;
    final context = focus?.context;
    return context == null ||
            !context.mounted ||
            ctx.read(_writing).any((one) => one.focus == focus)
        ? null
        : context
              .findAncestorStateOfType<EditableTextState>()
              ?.widget
              .controller;
  }

  bool now() => field()?.text.isNotEmpty ?? false;
  void focused() {
    typed.follow([?field()]);
    _looked(ctx);
  }

  FocusManager.instance.addListener(focused);
  ctx
    ..on(_writing).run((_) => focused())
    ..on(_looked).set((_) => now())
    ..on(ctx.dispose).run((_) {
      FocusManager.instance.removeListener(focused);
      typed.follow(const []);
    });
  typed.follow([?field()]);
  return now();
});

final _looked = Event<void>();

/// Tells whenever one of the fields that are followed now changes.
class _Watched {
  _Watched(this._changed);

  final VoidCallback _changed;
  final _fields = <TextEditingController>{};

  void follow(Iterable<TextEditingController> fields) {
    for (final field in _fields) {
      field.removeListener(_changed);
    }
    _fields
      ..clear()
      ..addAll(fields);
    for (final field in _fields) {
      field.addListener(_changed);
    }
  }
}
