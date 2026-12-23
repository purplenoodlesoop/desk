import "package:desk/claude/kelp/kind.dart";
import "package:desk/claude/kelp/lexer.dart";
import "package:desk/claude/kelp/reader.dart";

/// What the parts of a file or a piece of Kelp are, in order; what is left out
/// is plain.
List<Piece> kelpPieces(String source) {
  final lexer = Lexer(source)..run();
  final kinds = Reader(source, lexer.tokens).read();
  return [
      ...lexer.comments,
      for (final (index, token) in lexer.tokens.indexed)
        ..._tokenPieces(source, token, kinds[index]),
    ].where((piece) => piece.start < piece.end).toList()
    ..sort((left, right) => left.start.compareTo(right.start));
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
