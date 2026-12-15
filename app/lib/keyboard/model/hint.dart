import "package:desk/keyboard/model/command.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "hint.freezed.dart";

@freezed
sealed class Hint with _$Hint {
  const Hint._();

  const factory Hint.command(Command command) = CommandHint;
  const factory Hint.key(String label, String keys) = KeyHint;

  String get label => switch (this) {
    CommandHint(:final command) => command.label,
    KeyHint(:final label) => label,
  };

  String get keys => switch (this) {
    CommandHint(:final command) => command.keys,
    KeyHint(:final keys) => keys,
  };

  String get _verb => label.split(" ").first;

  String get _chord => keys.isEmpty ? "" : keys.substring(0, keys.length - 1);

  bool _joins(Hint next) =>
      _chord.isNotEmpty &&
      next._chord == _chord &&
      next._verb == _verb &&
      next.label != label;
}

extension HintLines on IList<Hint> {
  IList<(String, String)> get lines =>
      indexed.fold(const IListConst<(String, String)>([]), (lines, entry) {
        final (index, hint) = entry;
        if (index > 0 && this[index - 1]._joins(hint)) {
          final (_, keys) = lines.last;
          return lines.replace(lines.length - 1, (
            hint._verb,
            keys + hint.keys.substring(hint._chord.length),
          ));
        }
        return lines.add((hint.label, hint.keys));
      });
}
