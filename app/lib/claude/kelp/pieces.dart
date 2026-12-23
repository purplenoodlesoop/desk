import "package:desk/claude/kelp/kind.dart";
import "package:desk/claude/kelp/lexer.dart";
import "package:desk/claude/kelp/names.dart";
import "package:desk/claude/kelp/reader.dart";

/// The names that these files or pieces of Kelp declare, import and use.
Names kelpNames(Iterable<String> sources) {
  final names = Names();
  for (final source in sources) {
    final lexer = Lexer(source)..run();
    Reader(source, lexer.tokens, names).read();
  }
  return names;
}

/// What the parts of a file or a piece of Kelp are, in order; what is left out
/// is plain. [around] has the names of the code that the piece stands among.
List<Piece> kelpPieces(String source, {Names? around}) {
  final lexer = Lexer(source)..run();
  final kinds = Reader(source, lexer.tokens, Names(around)).read();
  return [
      ...lexer.comments,
      for (final (index, token) in lexer.tokens.indexed)
        ..._tokenPieces(source, token, kinds[index]),
    ].where((piece) => piece.start < piece.end).toList()
    ..sort((left, right) => left.start.compareTo(right.start));
}

final _notCode = RegExp(r"^-|\S/\S|\\|\.kelp\b");

/// Whether text between the words of an answer is Kelp: it uses a name that
/// the code [around] it tells or a word of the language, and no other with a
/// capital but `Name<...>`. A path, a command and other code are not.
bool isKelp(String source, Names around) {
  if (_notCode.hasMatch(source)) {
    return false;
  }
  final tokens = (Lexer(source)..run()).tokens;
  var known = false;
  for (final (index, Token(:kind, :start, :end)) in tokens.indexed) {
    final member = index > 0 && tokens[index - 1].kind == ".";
    // `with` is a word of the language at the beginning of a step.
    final step = index == 0 && source.startsWith(RegExp(r"with\b(?!\()"));
    if (step || keywords.contains(kind)) {
      known = true;
    } else if ((kind == "upper" || kind == "lower") && !member) {
      final told = around.knows(source.substring(start, end));
      final applied = tokens[index + 1].kind == "<";
      if (kind == "upper" && !told && !applied) {
        return false;
      }
      known = known || told;
    }
  }
  return known;
}

Iterable<Piece> _tokenPieces(String source, Token token, Kind kind) {
  final Token(:start, :end) = token;
  if (kind == Kind.character) {
    return textPieces(source, start, end, kind);
  }
  if (kind != Kind.string) {
    return [if (kind != Kind.plain) (kind: kind, start: start, end: end)];
  }
  final after = token.kind == "mid" || token.kind == "tail";
  final before = token.kind == "head" || token.kind == "mid";
  final from = after ? start + 1 : start;
  final to = before ? end - 2 : end;
  return [
    (kind: Kind.interpolation, start: start, end: from),
    ...textPieces(source, from, to, kind),
    (kind: Kind.interpolation, start: to, end: end),
  ];
}
