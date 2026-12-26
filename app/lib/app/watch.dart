import "package:caffeine/caffeine.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

abstract class Watch<T, R> extends StatelessWidget {
  const Watch({super.key});

  Store<T> get store;

  R pick(T value);

  bool same(R before, R after) => identical(before, after) || before == after;

  Widget show(BuildContext context, R value);

  @override
  Widget build(BuildContext context) =>
      show(context, context.select(store, pick, equals: same));
}
