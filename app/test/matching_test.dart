import "dart:math";

import "package:desk/keyboard/model/command.dart";
import "package:desk/palette/model/jump.dart";
import "package:desk/palette/model/matching.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_test/flutter_test.dart";

extension on String {
  bool hasInOrder(String query) =>
      query.toLowerCase().replaceAll(" ", "").split("").fold<int?>(0, (
        from,
        letter,
      ) {
        if (from == null) {
          return null;
        }
        final at = toLowerCase().indexOf(letter, from);
        return at < 0 ? null : at + 1;
      }) !=
      null;
}

void main() {
  final jumps = Command.values.map(Jump.command).toIList();

  test("every match holds the query's letters in order, prefixes first", () {
    final random = Random(7);
    for (var round = 0; round < 500; round++) {
      final label = jumps[random.nextInt(jumps.length)].label;
      final start = random.nextInt(label.length);
      final query = label.substring(
        start,
        start + random.nextInt(label.length - start) + 1,
      );
      final found = jumps.matching(query);
      expect(found.every((jump) => jump.label.hasInOrder(query)), isTrue);
      expect(
        jumps.where((jump) => jump.label.hasInOrder(query)).length,
        found.length,
      );
      final prefixed = found.indexWhere(
        (jump) => !jump.label.toLowerCase().startsWith(query.toLowerCase()),
      );
      if (prefixed >= 0) {
        expect(
          found
              .skip(prefixed)
              .any(
                (jump) =>
                    jump.label.toLowerCase().startsWith(query.toLowerCase()),
              ),
          isFalse,
          reason: query,
        );
      }
    }
    expect(jumps.matching(""), jumps);
  });
}
