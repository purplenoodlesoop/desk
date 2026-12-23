import "dart:math";

import "package:desk/claude/kelp/kind.dart";
import "package:desk/claude/kelp/lexer.dart";
import "package:desk/claude/kelp/names.dart";

typedef _Scope = Map<String, Kind>;

/// How a name stands in an expression: alone, called, or building a value
/// from fields.
enum _Use { bare, called, built }

const _binary = {
  "|>",
  "||",
  "&&",
  "==",
  "!=",
  "<",
  "<=",
  ">",
  ">=",
  "++",
  "+",
  "-",
  "*",
  "/",
  "%", //
};
const _closers = {"(": ")", "[": "]", "{": "}"};
const _literals = {"number", "string", "character"};
const _inTypeArguments = {"upper", "lower", ".", ",", "string", "fn"};
const _inArmHeads = {"upper", "lower", "_", ".", "-", "|", "as", ..._literals};

final _punctuation = RegExp(r"^[()\[\]{},._]$");

/// The index of the token that closes each bracket and each text with
/// interpolations, or -1.
List<int> _matchBrackets(List<Token> tokens) {
  final close = List.filled(tokens.length, -1);
  final open = <int>[];
  for (final (index, Token(:kind)) in tokens.indexed) {
    if (_closers.containsKey(kind) || kind == "head") {
      open.add(index);
    } else if (const ["tail", ")", "]", "}"].contains(kind)) {
      final from = open.lastIndexWhere((at) {
        final opener = tokens[at].kind;
        return opener == "head" ? kind == "tail" : _closers[opener] == kind;
      });
      final limit = open.lastIndexWhere((at) => tokens[at].kind == "head");
      if (from != -1 && from >= limit) {
        close[open[from]] = index;
        open.length = from;
      }
    }
  }
  return close;
}

/// Reads Kelp by its grammar and says what each name is. It never fails: what
/// it cannot read it steps over, so it takes pieces too - a signature, some
/// arms, an expression, steps with a line `...` between them. What a piece
/// could be only by its surroundings is guessed.
///
/// It follows `website/src/code/kelp/reader.ts` of
/// https://github.com/purplenoodlesoop/kelp line by line; a change belongs
/// there first, where it is held to the compiler (doc/highlighting.md).
class Reader {
  Reader(this._source, this._tokens, this._names)
    : _close = _matchBrackets(_tokens),
      _kinds = List.filled(_tokens.length, null);

  final String _source;
  final List<Token> _tokens;
  final List<int> _close;
  final List<Kind?> _kinds;

  /// What the reader learns of names goes here.
  final Names _names;
  List<_Scope> _scopes = [];
  var _at = 0;

  /// Inside a list in braces, where line breaks mean nothing.
  var _loose = false;

  /// The "->" that ends the guard being read, and so begins no lambda.
  var _arrow = -1;

  /// The piece has steps outside a function, so its `Type name = value` are
  /// steps too.
  var _steps = false;

  /// The piece has arms outside a match, so `(a, b) -> value` is one too.
  var _arms = false;

  /// The kind of every token. The second reading knows the names that the first
  /// one met.
  List<Kind> read() {
    for (var reading = 0; reading < 2; reading += 1) {
      _at = 0;
      _scopes = [{}];
      while (_kind() != "eof") {
        final from = _at;
        _item();
        if (_at == from) {
          _at += 1;
        }
      }
    }
    return [for (final (index, kind) in _kinds.indexed) kind ?? _unread(index)];
  }

  // Tokens

  /// The index of the token at or after `index` that counts here.
  int _from(int index) {
    var at = index;
    while (_loose && _kindOf(at) == "line") {
      at += 1;
    }
    return at;
  }

  String _kindOf(int index) =>
      index >= 0 && index < _tokens.length ? _tokens[index].kind : "eof";

  String _kindAt(int index) => _kindOf(_from(index));

  String _kind([int ahead = 0]) {
    _at = _from(_at);
    return _kindAt(_at + ahead);
  }

  String _text(int index) {
    final at = _from(index);
    if (at < 0 || at >= _tokens.length) {
      return "";
    }
    return _source.substring(_tokens[at].start, _tokens[at].end);
  }

  int _closeOf(int index) {
    final at = _from(index);
    return at >= 0 && at < _close.length ? _close[at] : -1;
  }

  /// Steps over a token, as `kind` when that is not what its spelling says.
  String _take([Kind? kind]) {
    _at = _from(_at);
    final text = _text(_at);
    if (kind != null) {
      _kinds[_at] = kind;
    }
    _at = min(_at + 1, _tokens.length - 1);
    return text;
  }

  bool _got(String kind) {
    final here = _kind() == kind;
    if (here) {
      _take();
    }
    return here;
  }

  /// Reads "( item, item )", or as much of it as there is.
  void _list(void Function() item) {
    final closer = _closers[_kind()] ?? ">";
    final loose = _loose;
    _take();
    _loose = closer == "}" || loose;
    while (_kind() != closer && !_closes()) {
      final from = _at;
      if (!_got(",")) {
        item();
      }
      if (_at == from) {
        _take();
      }
    }
    _got(closer);
    _loose = loose;
  }

  bool _closes() =>
      const ["eof", ")", "]", "}", "mid", "tail"].contains(_kind());

  Kind _unread(int index) {
    final kind = _kindOf(index);
    if (keywords.contains(kind)) {
      return Kind.keyword;
    }
    if (kind == "upper") {
      final next = _kindAt(index + 1);
      final text = _text(index);
      if (text == "True" || text == "False") {
        return Kind.literal;
      }
      return next == "."
          ? Kind.module
          : next == "("
          ? Kind.variant
          : _names.alone(text);
    }
    if (kind == "lower") {
      return _kindAt(index + 1) == "("
          ? Kind.function
          : _kindAt(index - 1) == "."
          ? Kind.field
          : (_names.bare(_text(index)) ?? Kind.local);
    }
    if (kind == "number" || kind == "character") {
      return kind == "number" ? Kind.number : Kind.character;
    }
    if (const ["string", "head", "mid", "tail"].contains(kind)) {
      return Kind.string;
    }
    if (kind == "line" || kind == "eof") {
      return Kind.plain;
    }
    return _punctuation.hasMatch(kind) ? Kind.punctuation : Kind.operator_;
  }

  // Scopes

  void _scoped(void Function() inside) {
    _scopes.add({});
    inside();
    _scopes.removeLast();
  }

  void _bind(Kind kind, [_Scope? into]) {
    if (_kind() == "_") {
      _take();
    } else {
      (into ?? _scopes.last)[_take(kind)] = kind;
    }
  }

  Kind _lookup(String name, _Use use) {
    final known =
        _scopes.reversed
            .where((scope) => scope.containsKey(name))
            .firstOrNull?[name] ??
        _names.bare(name);
    if (known != null) {
      return known;
    }
    if (use == _Use.bare) {
      return Kind.local;
    }
    _names.call(name);
    return Kind.function;
  }

  // Looking ahead: the index after something, or -1

  int _typeEnd(int index) {
    var at = _from(index);
    final kind = _kindAt(at);
    if (kind == "upper") {
      final qualified = _kindAt(at + 1) == "." && _kindAt(at + 2) == "upper";
      at = _argumentsEnd(qualified ? at + 3 : at + 1);
    } else if (kind == "lower") {
      at = _argumentsEnd(at + 1);
    } else if (kind == "(") {
      at = _after(at);
    } else if (kind != "fn") {
      return -1;
    }
    while (at != -1 && _kindAt(at) == "fn") {
      at = _from(at) + 1;
      if (_kindAt(at) == "[") {
        at = _after(at);
      }
      if (at == -1 || _kindAt(at) != "(") {
        return -1;
      }
      at = _after(at);
    }
    return at;
  }

  /// The index after the bracket that closes the one at `index`, or -1.
  int _after(int index) {
    final close = _closeOf(index);
    return close == -1 ? -1 : close + 1;
  }

  /// After the type arguments at `index`: `index` itself if there are none, -1
  /// if "<" compares.
  int _argumentsEnd(int index) {
    if (_kindAt(index) != "<") {
      return index;
    }
    var depth = 0;
    var at = _from(index);
    while (at != -1 && at < _tokens.length) {
      final kind = _kindOf(at);
      if (kind == "<") {
        depth += 1;
        at += 1;
      } else if (kind == ">") {
        depth -= 1;
        at += 1;
        if (depth == 0) {
          return at;
        }
      } else {
        at = _argumentEnd(at);
      }
    }
    return -1;
  }

  /// The index after a token between "<" and ">", or -1 if it cannot stand
  /// there.
  int _argumentEnd(int at) {
    final kind = _kindOf(at);
    final next = _kindOf(at + 1);
    if (kind == "(" || kind == "[") {
      return _after(at);
    }
    final fits =
        _inTypeArguments.contains(kind) ||
        // The size of `Go.Array<Byte, 32>`, and not a comparison with 32.
        (kind == "number" &&
            next == ">" &&
            const [",", "<"].contains(_kindAt(at - 1))) ||
        (kind == "line" && (_loose || next == ">" || next == ","));
    return fits ? at + 1 : -1;
  }

  /// The index of the name after the type at `index`, or -1.
  int _nameAfterType(int index) {
    final end = _typeEnd(index);
    return end > 0 && const ["lower", "_"].contains(_kindAt(end))
        ? _from(end)
        : -1;
  }

  /// The index of the name of the function that begins here, or -1.
  int _functionName() {
    bool opens(int index) => const ["(", "["].contains(_kindAt(index));
    if (_kind() == "lower" && opens(_at + 1)) {
      return _at;
    }
    final name = _nameAfterType(_at);
    return name > 0 && _kindAt(name) == "lower" && opens(name + 1) ? name : -1;
  }

  /// The indexes where the items between the brackets at `open` begin.
  List<int> _items(int open) {
    final close = _closeOf(open);
    final end = close < 0 ? _tokens.length - 1 : close;
    final starts = open + 1 < end ? [open + 1] : <int>[];
    var at = open + 1;
    while (at < end) {
      if (_kindOf(at) == "," && at + 1 < end) {
        starts.add(at + 1);
      }
      at = max(_close[at], at) + 1;
    }
    return starts;
  }

  /// Whether the parentheses at `open` have a `Type name` or a well-known type
  /// in them.
  bool _typed(int open) => _items(open).any(
    (item) =>
        _nameAfterType(item) > 0 ||
        ((isBuiltIn(_text(item)) || _kindAt(item + 1) == "<") &&
            const [",", ")"].contains(_kindAt(_typeEnd(item)))),
  );

  // Declarations, and the pieces that a file cannot have on its own

  void _item() {
    switch (_kind()) {
      case "line":
      case ",":
      case ")":
      case "]":
      case "}":
      case "...":
        _take();
      case "import":
      case "export":
        _import();
      case "opaque":
        _take();
      case "type":
        _type();
      case "effect":
      case "class":
        _members();
      case "instance":
        _instance();
      case "|":
        _take();
        if (_kind() == "upper") {
          _variant();
        }
      case "else":
        if (const ["->", "lower"].contains(_kind(1))) {
          _arm();
        } else {
          _take();
        }
      default:
        _loneItem();
    }
  }

  /// Whether a step `with` stands here, and no signature that begins with a
  /// type variable.
  bool _loneWith() {
    final open = _at + 2;
    final signature =
        _kindAt(open) == "[" ||
        (_kindAt(open) == "(" &&
            (_typed(open) || _kindAt(_after(open)) == "{"));
    return _withAhead(_assign()) && (_kindAt(_at + 1) != "lower" || !signature);
  }

  void _loneItem() {
    if (_at == 0 && _text(0) == "with" && _isWhole(1)) {
      _take(Kind.keyword);
      return;
    }
    if (!_loneWith() && _declaration()) {
      return;
    }
    if (_armAhead()) {
      _arms = true;
      _arm();
    } else if (_loneRow()) {
      _row();
    } else if (_loneType()) {
      _typeOnItsOwn();
    } else {
      _steps = true;
      _step();
    }
  }

  bool _declaration() {
    final name = _functionName();
    if (name >= 0) {
      return _functionOnItsOwn(name);
    }
    final constant = _nameAfterType(_at);
    final next = constant < 0 ? "" : _kindAt(constant + 1);
    if (_kindAt(constant) != "lower" ||
        !const ["=", "line", "eof", ","].contains(next)) {
      return false;
    }
    _typeExpression();
    final known = next == ","
        ? Kind.parameter
        : _steps
        ? Kind.local
        : Kind.constant;
    final text = _text(_at);
    _take(known);
    if (_got("=")) {
      _scoped(_expression);
    }
    if (known == Kind.constant) {
      _names.declare(text, known);
    } else {
      _scopes.first[text] = known;
    }
    return true;
  }

  /// A function, a signature without a body, or a method of an instance; false
  /// for a call.
  bool _functionOnItsOwn(int name) {
    if (name == _at && _kindAt(name + 1) == "(") {
      final items = _items(name + 1);
      final body =
          _closeOf(name + 1) >= 0 && _kindAt(_closeOf(name + 1) + 1) == "{";
      final typed = _typed(name + 1);
      if (!typed && !body) {
        return false;
      }
      if (!typed && items.isNotEmpty) {
        _method();
        return true;
      }
    }
    final text = _text(name);
    _function();
    _names.declare(text, Kind.function);
    return true;
  }

  /// Whether a pattern and "->", or a pattern and its guard, stand here.
  bool _armAhead() {
    final first = _at;
    final start = _kind();
    if (start == "lower" || start == "_" || start == "->") {
      return false;
    }
    final name = _nameAfterType(first);
    if (name > 0 && const ["->", "if"].contains(_kindAt(name + 1))) {
      return true;
    }
    var at = first;
    while (_inArmHeads.contains(_kindAt(at)) || _closeOf(at) >= 0) {
      at = max(_closeOf(at), at) + 1;
    }
    final kind = _kindAt(at);
    if (at == first || (kind != "->" && kind != "if")) {
      return false;
    }
    if (kind == "->" && start == "(" && at == _closeOf(first) + 1) {
      // A lambda takes a product apart in parentheses of its own, so with the
      // name of a field, or with a variant or a literal beside something else,
      // this is an arm.
      final items = _items(first);
      final named = items.any(
        (item) => _kindAt(item) == "..." || _kindAt(item + 1) == "=",
      );
      final fixed = items.any(
        (item) =>
            const ["upper", "-", "[", ..._literals].contains(_kindAt(item)),
      );
      return _arms || named || (items.length > 1 && fixed && !_typed(first));
    }
    return true;
  }

  /// Whether the whole piece is a list of requirements, `[Orders, Go]`, and no
  /// array.
  bool _loneRow() {
    final end = _closeOf(_at) + 1;
    if (_kind() != "[" || !_isWhole(end)) {
      return false;
    }
    final items = _items(_at);
    bool known(int item) =>
        const [Kind.effect, Kind.class_].contains(_names.of(_text(item)));
    return items.every(
          (item) => const [",", "]"].contains(_kindAt(_typeEnd(item))),
        ) &&
        items.any((item) => _kindAt(item) == "upper" && known(item));
  }

  /// Whether the whole piece is a type.
  bool _loneType() {
    final end = _typeEnd(_at);
    if (end < 0 || !_isWhole(end)) {
      return false;
    }
    final kind = _kind();
    if (kind == "(" && _closeOf(_at) + 1 == end) {
      final types = _items(_at).every((item) {
        final name = _text(item);
        return _kindAt(item) == "upper" &&
            const [",", ")"].contains(_kindAt(_typeEnd(item))) &&
            !const ["True", "False"].contains(name) &&
            _names.alone(name) != Kind.variant;
      });
      return _typed(_at) || (types && end > _at + 2);
    }
    return kind != "lower" || end > _at + 1;
  }

  bool _isWhole(int end) {
    final rest = _kindAt(end) == "line" ? end + 1 : end;
    return _at == 0 && _kindAt(rest) == "eof";
  }

  void _typeOnItsOwn() {
    final name = _text(_at);
    if (_kind() != "upper" || _typeEnd(_at) != _argumentsEnd(_at + 1)) {
      _typeExpression();
    } else if (name == "True" || name == "False") {
      _take(Kind.literal);
    } else {
      // `Fail<String>` is an effect here as it is in brackets.
      _take(_names.alone(name));
      _typeArguments();
    }
  }

  void _import() {
    _got("export");
    _got("import");
    if (_kind() == "lower" && _kind(1) == "string") {
      _take(Kind.keyword);
      _take(Kind.external_);
      _got("as");
      if (_kind() == "upper") {
        _names.go(_take(Kind.module));
      }
      return;
    }
    final path = <String>[];
    while (_kind() == "upper") {
      path.add(_take(Kind.module));
      if (!_got(".")) {
        break;
      }
    }
    final alias = _got("as") && _kind() == "upper"
        ? _take(Kind.module)
        : path.lastOrNull;
    _names.module(alias ?? "");
    if (_kind() == "(") {
      _list(() {
        final name = _text(_at);
        _names.import(name, path.join("."));
        _take(
          _kind() == "upper" ? _names.of(name) ?? Kind.type : Kind.function,
        );
      });
    }
  }

  /// `<a, b>` after a declared name.
  void _variables() {
    if (_kind() == "<") {
      _kinds[_at] = Kind.punctuation;
      _list(() {
        _take(Kind.typeVariable);
      });
      _closedAngle();
    }
  }

  void _closedAngle() {
    if (_kindOf(_at - 1) == ">") {
      _kinds[_at - 1] = Kind.punctuation;
    }
  }

  void _type() {
    _take();
    final at = _at;
    final name = _take(Kind.type);
    _names.declare(name, Kind.type);
    _variables();
    if (_kind() == "(") {
      _fields();
    }
    if (!_got("=")) {
      return;
    }
    if (_kind() == "[") {
      _kinds[at] = Kind.effect;
      _names.declare(name, Kind.effect);
      _row(Kind.effect);
    } else if (_kind() == "|" ||
        (_kind() == "upper" && const ["(", "|"].contains(_kind(1)))) {
      _got("|");
      while (_kind() == "upper") {
        _variant();
        if (!_got("|")) {
          break;
        }
      }
    } else {
      _typeExpression();
    }
  }

  void _variant() {
    _names.declare(_text(_at), Kind.variant);
    _take(Kind.variant);
    if (_kind() == "(") {
      _fields();
    }
  }

  /// `(Type name as "external", ...)`; also the parts of a tuple, which have no
  /// names.
  void _fields() {
    _list(() {
      _typeExpression();
      if (const ["upper", "lower"].contains(_kind())) {
        _take(Kind.field);
      }
      if (_got("as") && _kind() == "string") {
        _take(Kind.external_);
      }
    });
  }

  /// An effect with its operations, or a class with its methods.
  void _members() {
    final kind = _take() == "effect" ? Kind.effect : Kind.class_;
    if (_kind() == "upper") {
      _names.declare(_text(_at), kind);
      _take(kind);
    }
    _variables();
    if (_kind() == "[") {
      _row(Kind.class_);
    }
    if (_kind() == "{") {
      _list(() {
        if (_functionName() >= 0) {
          _function();
        }
      });
    }
  }

  void _instance() {
    _take();
    if (_kind(1) == ".") {
      _take(Kind.module);
      _take();
    }
    if (_kind() == "upper") {
      _names.see(_text(_at), Kind.class_, Sure.certain);
      _take(Kind.class_);
    }
    _typeArguments();
    if (_kind() == "[") {
      _row(Kind.class_);
    }
    if (_kind() == "{") {
      _list(() {
        if (_kind() == "lower") {
          _method();
        }
      });
    }
  }

  /// `name(a, b) { ... }` in an instance.
  void _method() {
    _take(Kind.declaration);
    _scoped(() {
      if (_kind() == "(") {
        _list(() {
          if (const ["lower", "_"].contains(_kind())) {
            _bind(Kind.parameter);
          }
        });
      }
      if (_kind() == "{") {
        _block();
      }
    });
  }

  void _function() {
    if (_functionName() != _at) {
      _typeExpression();
    }
    _take(Kind.declaration);
    if (_kind() == "[") {
      _row();
    }
    _scoped(() {
      if (_kind() == "(") {
        _list(() {
          _typeExpression();
          if (const ["lower", "_"].contains(_kind())) {
            _bind(Kind.parameter);
          }
        });
      }
      if (_kind() == "{") {
        _block();
      }
    });
  }

  /// Requirements in brackets; `only` where nothing but effects or nothing but
  /// classes can stand.
  void _row([Kind? only]) {
    _list(() {
      if (_kind() != "upper") {
        if (_kind() == "lower") {
          _take(Kind.typeVariable);
        }
        return;
      }
      if (_kind(1) == "." && _kind(2) == "upper") {
        _take(Kind.module);
        _take();
      }
      final name = _text(_at);
      if (only != null) {
        _names.see(name, only, Sure.certain);
      } else if (_appliedToVariable(_at + 1)) {
        _names.see(name, Kind.class_, Sure.oneVariable);
      } else {
        _names.see(name, Kind.effect, Sure.otherwise);
      }
      final kind = only ?? _names.of(name);
      _take(kind == Kind.class_ ? Kind.class_ : Kind.effect);
      _typeArguments();
    });
  }

  /// Whether `<a>`, `<f<a>>` or `<Each<f, a>>` stands at `index`.
  bool _appliedToVariable(int index) =>
      _kindAt(index) == "<" &&
      (_kindAt(index + 1) == "lower" || _text(index + 1) == "Each") &&
      _kindAt(_argumentsEnd(index + 2)) == ">";

  // Types

  void _typeExpression() {
    final kind = _kind();
    if (kind == "upper") {
      if (_kind(1) == "." && _kind(2) == "upper") {
        _take(Kind.module);
        _take();
      }
      _names.meet(_take(Kind.type));
      _typeArguments();
    } else if (kind == "lower") {
      _take(Kind.typeVariable);
      _typeArguments();
    } else if (kind == "(") {
      _fields();
    }
    while (_kind() == "fn") {
      _take();
      if (_kind() == "[") {
        _row(Kind.effect);
      }
      if (_kind() == "(") {
        _list(_typeExpression);
      }
    }
  }

  void _typeArguments() {
    if (_kind() != "<") {
      return;
    }
    _kinds[_at] = Kind.punctuation;
    _list(() {
      if (_kind() == "[") {
        _row(Kind.effect);
      } else {
        _typeExpression();
      }
    });
    _closedAngle();
  }

  // Expressions

  void _block() {
    final loose = _loose;
    _take();
    _loose = false;
    _scoped(() {
      while (!const ["}", "eof", "mid", "tail"].contains(_kind())) {
        final from = _at;
        if (!_got("line")) {
          _step();
        }
        if (_at == from) {
          _take();
        }
      }
    });
    _got("}");
    _loose = loose;
  }

  /// The index of the "=" that makes a step a binding, or -1.
  int _assign() {
    // `with Map<String, Int> counts = ...`
    final typed = _text(_at) == "with" && _kindAt(_at + 1) == "upper";
    final from = typed ? _at + 1 : _at;
    var at = max(_typeEnd(from), from);
    while (at < _tokens.length) {
      final kind = _kindOf(at);
      if (kind == "=") {
        return at;
      }
      final close = _close[at];
      if (const [
        "eof",
        "line",
        ",",
        ")",
        "]",
        "}",
        "mid",
        "tail",
      ].contains(kind)) {
        return -1;
      }
      if (close < 0 && (_closers.containsKey(kind) || kind == "head")) {
        return -1;
      }
      at = max(close, at) + 1;
    }
    return -1;
  }

  /// Whether a step `with f(x)` or `with name = f(x)` begins here. `with` is no
  /// reserved word: it is read so only where something follows that cannot
  /// follow a name.
  bool _withAhead(int assign) {
    if (_text(_at) != "with") {
      return false;
    }
    return assign == -1
        ? const [
            "upper",
            "lower",
            "head",
            "if",
            "match",
            "fn",
            ..._literals,
          ].contains(_kind(1))
        : assign > _at + 1;
  }

  void _step() {
    final assign = _assign();
    if (_withAhead(assign)) {
      _take(Kind.keyword);
    }
    if (assign <= _at) {
      _expression();
      return;
    }
    final bound = <String, Kind>{};
    final last = _kindAt(assign - 1);
    final typed =
        assign - 1 > _at &&
        (last == "lower" || last == "_") &&
        _kindAt(assign - 2) != "as";
    if (typed) {
      _typeExpression();
      _bind(Kind.local, bound);
    } else {
      _pattern(Kind.local, bound);
    }
    _at = assign;
    _take();
    void keep() => _scopes.last.addAll(bound);
    // Only a function may name itself; anywhere else the name is still what it
    // was outside.
    if (_lambdaAhead()) {
      keep();
    }
    _expression();
    keep();
  }

  void _expression() {
    _unary(piped: false);
    while (_binary.contains(_kind())) {
      final piped = _take() == "|>";
      _unary(piped: piped);
    }
  }

  void _unary({required bool piped}) {
    if (_kind() == "-" && _kind(1) == "number") {
      _take(Kind.number);
      _take();
      _postfix(piped: piped, capital: false);
    } else if (_kind() == "-" || _kind() == "!") {
      _take();
      _unary(piped: false);
    } else {
      _postfix(
        piped: piped,
        capital: _primary(piped: piped),
      );
    }
  }

  /// Calls and fields after a value; `capital` when that ends with a name such
  /// calls can have.
  void _postfix({required bool piped, required bool capital}) {
    var upper = capital;
    for (;;) {
      final kind = _kind();
      if (kind == "(") {
        _arguments();
        upper = false;
      } else if (kind == "<" && upper && _use(_at, upper: true) != _Use.bare) {
        _typeArguments();
      } else if (kind == "." && const ["lower", "upper"].contains(_kind(1))) {
        _take();
        upper = _kind() == "upper";
        final called = _use(_at + 1, upper: upper) != _Use.bare;
        final last = !const [".", "("].contains(_kind(1));
        _take(called || (piped && last) ? Kind.function : Kind.field);
      } else {
        return;
      }
    }
  }

  /// How the name before `index` is used.
  _Use _use(int index, {required bool upper}) {
    if (upper && _kindAt(index) == "<") {
      final end = _argumentsEnd(index);
      return end > 0 && _kindAt(end) == "("
          ? _use(end, upper: false)
          : _Use.bare;
    }
    if (_kindAt(index) != "(") {
      return _Use.bare;
    }
    final built = _items(_from(index)).any(
      (item) =>
          _kindAt(item) == "..." ||
          (const ["lower", "upper"].contains(_kindAt(item)) &&
              _kindAt(item + 1) == "="),
    );
    return built ? _Use.built : _Use.called;
  }

  /// The values between brackets, with the names of fields.
  void _arguments() {
    _list(() {
      if (_got("...")) {
        if (!const [",", ")", "]"].contains(_kind())) {
          _expression();
        }
        return;
      }
      if (const ["lower", "upper"].contains(_kind()) && _kind(1) == "=") {
        _take(Kind.field);
        _take();
      }
      _expression();
    });
  }

  bool _lambdaAhead() {
    final close = _closeOf(_at);
    return _kind() == "(" &&
        close > 0 &&
        _kindAt(close + 1) == "->" &&
        _from(close + 1) != _arrow;
  }

  /// Reads one value, and says whether it ends with a capitalized name.
  bool _primary({required bool piped}) {
    switch (_kind()) {
      case "upper":
      case "lower":
        return _name(piped: piped);
      case "(":
        if (_lambdaAhead()) {
          _lambda();
        } else {
          _arguments();
        }
        return false;
      case "[":
        _arguments();
        return false;
      case "{":
        _block();
        return false;
      case "head":
        _interpolated();
        return false;
      case "if":
        _if();
        return false;
      case "match":
        _match();
        return false;
      case "abort":
        _take();
        _expression();
        return false;
      case "number":
      case "character":
      case "string":
      case "...":
      case "_":
        _take();
        return false;
      default:
        return false;
    }
  }

  void _interpolated() {
    final loose = _loose;
    _loose = false;
    _take();
    while (!const ["tail", "eof"].contains(_kind())) {
      final from = _at;
      if (!_got("mid")) {
        _expression();
      }
      if (_at == from) {
        _take();
      }
    }
    _got("tail");
    _loose = loose;
  }

  bool _name({required bool piped}) {
    final at = _at;
    final text = _text(at);
    _Use how(int index, {required bool upper}) {
      final use = _use(index, upper: upper);
      final last = !const ["(", "."].contains(_kindAt(index));
      return piped && last ? _Use.called : use;
    }

    if (_kind() == "lower") {
      _take(_lookup(text, how(at + 1, upper: false)));
      return false;
    }
    if (_kind(1) != "." || !const ["upper", "lower"].contains(_kind(2))) {
      _take(text == "True" || text == "False" ? Kind.literal : Kind.variant);
      return true;
    }
    final member = _text(at + 2);
    if (_kind(2) == "lower") {
      _take(_names.qualifier(text, member));
      _take();
      _take(Kind.function);
      return false;
    }
    _take(Kind.module);
    _take();
    final go = _names.isGo(text);
    if (!go && _kind(1) == "." && _kind(2) == "lower") {
      // Repo.Users.find: an effect or a class of a module, and its member.
      _take(_names.of(member) == Kind.class_ ? Kind.class_ : Kind.effect);
      _take();
      _take(Kind.function);
      return false;
    }
    final use = how(_at + 1, upper: true);
    // A piece may lack the import, and then such a name is Go's more often than
    // not.
    final foreign = go || (!_names.isModule(text) && text != "Prelude");
    _take(
      !foreign || use == _Use.built
          ? Kind.variant
          : use == _Use.called
          ? Kind.function
          : Kind.constant,
    );
    return true;
  }

  void _lambda() {
    _scoped(() {
      _list(() {
        if (_nameAfterType(_at) > 0) {
          _typeExpression();
          _bind(Kind.parameter);
        } else {
          _pattern(Kind.parameter);
        }
      });
      _take();
      _expression();
    });
  }

  void _if() {
    _take();
    _expression();
    if (_kind() == "{") {
      _block();
    }
    if (_got("else")) {
      if (_kind() == "if") {
        _if();
      } else if (_kind() == "{") {
        _block();
      }
    }
  }

  void _match() {
    _take();
    _expression();
    if (_kind() == "{") {
      _list(_arm);
    }
  }

  // Arms and patterns

  void _arm() {
    _scoped(() {
      if (_got("else")) {
        if (const ["lower", "_"].contains(_kind())) {
          _bind(Kind.local);
        }
      } else if (!_operation()) {
        _pattern(Kind.local);
      }
      if (_kind() == "if") {
        _guard();
      }
      if (_got("->")) {
        _expression();
      }
    });
  }

  void _guard() {
    final outer = _arrow;
    var at = _at;
    while (!const [
      "->",
      "eof",
      ")",
      "]",
      "}",
      "mid",
      "tail",
    ].contains(_kindAt(at))) {
      at = max(_closeOf(at), _from(at)) + 1;
    }
    _arrow = _from(at);
    _take();
    _expression();
    _arrow = outer;
  }

  /// `Effect.operation(...)` at the head of an arm.
  bool _operation() {
    if (_kind() != "upper" || _kind(1) != ".") {
      return false;
    }
    if (_kind(2) == "upper" && _kind(3) == "." && _kind(4) == "lower") {
      _take(Kind.module);
      _take();
    }
    if (_kind(2) != "lower") {
      return false;
    }
    _names.see(_text(_at), Kind.effect, Sure.certain);
    _take(Kind.effect);
    _take();
    _take(Kind.function);
    if (_kind() == "(") {
      _list(() {
        _pattern(Kind.parameter);
      });
    }
    return true;
  }

  /// A pattern; the names it binds are of this kind, and go into the innermost
  /// scope or `into`.
  void _pattern(Kind kind, [_Scope? into]) {
    do {
      _onePattern(kind, into);
      while (_got("as")) {
        if (_kind() == "lower") {
          _bind(kind, into);
        }
      }
    } while (_got("|"));
  }

  void _onePattern(Kind kind, [_Scope? into]) {
    final here = _kind();
    if (const ["upper", "(", "fn"].contains(here) && _nameAfterType(_at) > 0) {
      _typeExpression();
      _bind(kind, into);
    } else if (here == "lower" || here == "_") {
      _bind(kind, into);
    } else if (here == "-" && _kind(1) == "number") {
      _take(Kind.number);
      _take();
    } else if (here == "upper") {
      _variantPattern(kind, into);
    } else if (here == "(" || here == "[") {
      _parts(kind, into);
    } else if (_literals.contains(here)) {
      _take();
    }
  }

  void _variantPattern(Kind kind, [_Scope? into]) {
    final text = _text(_at);
    if (_kind(1) == "." && _kind(2) == "upper") {
      _take(Kind.module);
      _take();
      _take(Kind.variant);
    } else {
      _take(text == "True" || text == "False" ? Kind.literal : Kind.variant);
    }
    if (_kind() == "(") {
      _parts(kind, into);
    }
  }

  /// The parts of a product or an array, with the names of fields and "..." for
  /// the rest.
  void _parts(Kind kind, [_Scope? into]) {
    _list(() {
      if (_got("...")) {
        if (_kind() == "lower") {
          _bind(kind, into);
        }
        return;
      }
      if (const ["lower", "upper"].contains(_kind()) && _kind(1) == "=") {
        _take(Kind.field);
        _take();
      }
      _pattern(kind, into);
    });
  }
}
