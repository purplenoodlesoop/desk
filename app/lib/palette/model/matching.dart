import "package:desk/palette/model/jump.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

extension Score on String {
  int? scoreFor(String query) {
    final text = toLowerCase();
    final typed = query.toLowerCase();
    final wanted = typed.replaceAll(" ", "");
    if (wanted.isEmpty) {
      return 0;
    }
    if (text.startsWith(typed)) {
      return 3000 - text.length;
    }
    final contained = text.indexOf(typed);
    if (contained >= 0) {
      return 2000 - contained - text.length;
    }
    final found = wanted.split("").fold<(int, int, int)?>((0, 0, -2), (
      state,
      letter,
    ) {
      if (state == null) {
        return null;
      }
      final (from, score, last) = state;
      final at = text.indexOf(letter, from);
      if (at < 0) {
        return null;
      }
      final start = at == 0 || text[at - 1] == " " || text[at - 1] == "-";
      return (
        at + 1,
        score + (at == last + 1 ? 5 : 0) + (start ? 8 : 0) - (at - from),
        at,
      );
    });
    return found == null ? null : 1000 + found.$2 - text.length;
  }
}

extension Matching on IList<Jump> {
  IList<Jump> matching(String query) => query.trim().isEmpty
      ? this
      : map((entry) => (entry: entry, score: entry.label.scoreFor(query)))
            .where((scored) => scored.score != null)
            .toIList()
            .sort((a, b) => (b.score ?? 0).compareTo(a.score ?? 0))
            .map((scored) => scored.entry)
            .toIList();
}
