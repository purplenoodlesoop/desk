import "dart:math";

import "package:desk/claude/kelp/kind.dart";

/// A token of Kelp. The [kind] of a keyword, an operator or a bracket is its
/// own spelling. A text with interpolations is a "head", the tokens of the
/// first expression, a "mid" for each further one, and a "tail". A line break
/// is a token only where it ends something.
class Token {
  const Token(this.kind, this.start, this.end);

  final String kind;
  final int start;
  final int end;
}

const keywords = {
  "import",
  "as",
  "export",
  "opaque",
  "type",
  "effect",
  "class",
  "instance",
  "fn",
  "match",
  "if",
  "else",
  "abort",
};

final _word = RegExp("[A-Za-z_][A-Za-z0-9_]*");
final _capitalized = RegExp("^_*[A-Z]");
final _letter = RegExp("[A-Za-z_]");
final _digit = RegExp("[0-9]");
final _number = RegExp(
  "(?:0x[0-9A-Fa-f_]+|0b[01_]+|0o[0-7_]+"
  r"|[0-9][0-9_]*(?:\.[0-9][0-9_]*)?(?:e-?[0-9][0-9_]*)?)[A-Za-z0-9_]*",
);
final _sign = RegExp(
  r"\.\.\.|->|\|>|\|\||&&|==|!=|<=|>=|\+\+|[+\-*/%!<>=|()\[\]{},.]",
);
final _character = RegExp(r"'(?:\\[^\n]|[^'\\\n])*'");
final _doc = RegExp("^///(?!/)");
final _escape = RegExp(r"""\\(?:[ntr0"'\\$]|u\{[0-9A-Fa-f]{1,6}\})|\\[\s\S]""");

/// A line that ends in one of these goes on in the next line.
const _continuing = {
  ",",
  "=",
  "->",
  "(",
  "[",
  "{",
  "|>",
  "||",
  "&&",
  "==",
  "!=",
  "<",
  "<=",
  ">=",
  "++",
  "+",
  "-",
  "*",
  "/",
  "%",
};

/// A line that begins with one of these goes on from the line before.
const _joining = {".", "...", "|>", "|"};
const _openers = {")": "(", "]": "[", "}": "{"};

/// Splits Kelp into tokens as its compiler does.
class Lexer {
  Lexer(this._source);

  final String _source;
  final tokens = <Token>[];
  final comments = <Piece>[];
  final _open = <String>[];
  final _holes = <({int end, bool multi})>[];

  /// What [_holeEnd] found, so that texts inside texts are not read again and
  /// again.
  final _ends = <int, int>{};
  var _at = 0;
  var _last = "";
  var _line = -1;

  void run() {
    while (_at < _source.length) {
      final hole = _holes.lastOrNull;
      if (hole != null && _at >= hole.end) {
        _holes.removeLast();
        _text(1, multi: hole.multi, first: false);
      } else {
        _next();
      }
    }
    if (_line >= 0) {
      _emit("eof", 0);
    }
    tokens.add(Token("eof", _at, _at));
  }

  void _next() {
    final sort = _source[_at];
    if (sort == "\n" || sort == ";") {
      _line = _line < 0 ? _at : _line;
      _at += 1;
    } else if (_source.startsWith("//", _at)) {
      _comment();
    } else if (sort == '"') {
      final multi = _source.startsWith('"""', _at);
      _text(multi ? 3 : 1, multi: multi, first: true);
    } else if (sort == "'") {
      _maybe("character", _match(_character));
    } else if (_letter.hasMatch(sort)) {
      final text = _match(_word) ?? sort;
      _emit(_kindOfWord(text), text.length);
    } else if (_digit.hasMatch(sort)) {
      _maybe("number", _match(_number));
    } else {
      final text = _match(_sign);
      _maybe(text ?? "", text);
    }
  }

  String? _match(RegExp pattern) => pattern.matchAsPrefix(_source, _at)?[0];

  /// The first letter after any underscores decides.
  static String _kindOfWord(String text) {
    if (text == "_" || keywords.contains(text)) {
      return text;
    }
    return _capitalized.hasMatch(text) ? "upper" : "lower";
  }

  void _comment() {
    final line = _source.indexOf("\n", _at);
    final end = line < 0 ? _source.length : line;
    final text = _source.substring(_at, end);
    var length = text.length;
    while (text[length - 1] == "\r") {
      length -= 1;
    }
    comments.add((
      kind: _doc.hasMatch(text) ? Kind.doc : Kind.comment,
      start: _at,
      end: _at + length,
    ));
    _at = end;
  }

  /// A token, or one character that is no part of Kelp.
  void _maybe(String kind, String? text) {
    if (text == null) {
      _at += 1;
    } else {
      _emit(kind, text.length);
    }
  }

  /// The piece of a text that begins with [lead] characters of quotes or with
  /// the "}" of a hole.
  void _text(int lead, {required bool multi, required bool first}) {
    final quotes = multi ? '"""' : '"';
    var at = _at + lead;
    while (at < _source.length) {
      if (_source[at] == "\n" && !multi) {
        break;
      }
      if (_source.startsWith(quotes, at)) {
        _emit(first ? "string" : "tail", at + quotes.length - _at);
        return;
      }
      final end = _source.startsWith(r"${", at) ? _holeEnd(at + 2) : -1;
      if (end >= 0) {
        _emit(first ? "head" : "mid", at + 2 - _at);
        _holes.add((end: end, multi: multi));
        return;
      }
      at += _escapes(at) ? 2 : 1;
    }
    _emit(first ? "string" : "tail", min(at, _source.length) - _at);
  }

  bool _escapes(int at) =>
      _source[at] == r"\" && !_source.startsWith("\n", at + 1);

  void _emit(String kind, int length) {
    if (_line >= 0) {
      if (kind != "mid" && kind != "tail" && _breaks(kind)) {
        tokens.add(Token("line", _line, _line + 1));
      }
      _line = -1;
    }
    if (kind == "eof") {
      return;
    }
    tokens.add(Token(kind, _at, _at + length));
    _at += length;
    _last = kind;
    _nest(kind);
  }

  /// Whether the line break before a token of this kind ends something.
  bool _breaks(String next) =>
      _last.isNotEmpty &&
      !_continuing.contains(_last) &&
      (_open.isEmpty || _open.last == "{") &&
      !_joining.contains(next);

  void _nest(String kind) {
    if (const ["(", "[", "{", "head"].contains(kind)) {
      _open.add(kind);
      return;
    }
    if (kind == "mid" || kind == "tail") {
      _open.length =
          max(_open.lastIndexOf("head"), 0) + (kind == "mid" ? 1 : 0);
      return;
    }
    final opener = _openers[kind];
    final at = opener == null ? -1 : _open.lastIndexOf(opener);
    if (at > _open.lastIndexOf("head")) {
      _open.length = at;
    }
  }

  /// Where the "}" of the interpolation stands whose code begins at [from], or
  /// -1.
  int _holeEnd(int from) => _ends[from] ??= _findHoleEnd(from);

  int _findHoleEnd(int from) {
    var braces = 0;
    var at = from;
    while (at < _source.length) {
      final sort = _source[at];
      if (sort == "}" && braces == 0) {
        return at;
      }
      if (sort == '"') {
        at = _textEnd(at);
        if (at == -1) {
          return -1;
        }
      } else if (sort == "'") {
        at = _character.matchAsPrefix(_source, at)?.end ?? at + 1;
      } else if (_source.startsWith("//", at)) {
        final line = _source.indexOf("\n", at);
        at = line == -1 ? _source.length : line;
      } else {
        braces += sort == "{"
            ? 1
            : sort == "}"
            ? -1
            : 0;
        at += 1;
      }
    }
    return -1;
  }

  /// The end of the text whose opening quotes stand at [from], or -1.
  int _textEnd(int from) {
    final quotes = _source.startsWith('"""', from) ? '"""' : '"';
    var at = from + quotes.length;
    while (at < _source.length) {
      if (_source[at] == "\n" && quotes == '"') {
        return -1;
      }
      if (_source.startsWith(quotes, at)) {
        return at + quotes.length;
      }
      if (_escapes(at)) {
        at += 2;
      } else if (_source.startsWith(r"${", at)) {
        final end = _holeEnd(at + 2);
        at = end == -1 ? at + 2 : end + 1;
      } else {
        at += 1;
      }
    }
    return -1;
  }
}

/// The pieces of a text or a character: its escapes, and the rest.
Iterable<Piece> textPieces(String source, int start, int end, Kind kind) sync* {
  var from = start;
  for (final match in _escape.allMatches(source.substring(start, end))) {
    final text = match[0]!;
    if (text.length == 2 && !r"""ntr0"'\$""".contains(text[1])) {
      continue;
    }
    yield (kind: kind, start: from, end: start + match.start);
    from = start + match.end;
    yield (kind: Kind.escape, start: start + match.start, end: from);
  }
  yield (kind: kind, start: from, end: end);
}
