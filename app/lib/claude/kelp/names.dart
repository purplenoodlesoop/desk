import "package:desk/claude/kelp/kind.dart";

/// The effects of the libraries that ship with Kelp, and the module of each: a
/// file does not say whether an imported name is a type, an effect or a class.
const _effects = {
  "Go": "Std.Prelude",
  "Async": "Std.Prelude",
  "Fail": "Std.Prelude",
  "State": "Std.Prelude",
  "Test": "Std.Prelude",
  "Bench": "Std.Prelude",
  "Clock": "Std.Time",
  "Log": "Std.Log",
  "Random": "Std.Random",
  "Commands": "Lib.Command",
  "DBus": "Lib.DBus",
  "Firewall": "Lib.Firewall",
  "Http": "Lib.Http",
  "HttpStreams": "Lib.Http",
  "Network": "Lib.Network",
  "Sqlite": "Lib.Sqlite",
  "WireGuard": "Lib.WireGuard",
};

/// Their classes.
const _classes = {
  "Eq": "Std.Prelude",
  "Ord": "Std.Prelude",
  "Show": "Std.Prelude",
  "Textual": "Std.Prelude",
  "Hash": "Std.Prelude",
  "Num": "Std.Prelude",
  "Integral": "Std.Prelude",
  "Fractional": "Std.Prelude",
  "Bounded": "Std.Prelude",
  "Append": "Std.Prelude",
  "Empty": "Std.Prelude",
  "Functor": "Std.Prelude",
  "Applicative": "Std.Prelude",
  "Monad": "Std.Prelude",
  "Foldable": "Std.Prelude",
  "Traversable": "Std.Prelude",
  "Known": "Std.Prelude",
  "Arbitrary": "Std.Test",
  "Binary": "Std.Bytes",
  "Bits": "Std.Bits",
  "FromJson": "Std.Json",
  "Sink": "Std.Chan",
  "Source": "Std.Chan",
  "ToJson": "Std.Json",
  "Column": "Lib.Sqlite",
  "Described": "Lib.Protobuf",
  "FromFlag": "Lib.Flags",
  "FromRow": "Lib.Sqlite",
  "Message": "Lib.Protobuf",
  "Options": "Lib.Flags",
  "ToRow": "Lib.Sqlite",
  "Value": "Lib.Protobuf",
};

/// The operations and methods of the effects and classes named like a module,
/// whose functions are written the same way: `Random.between` is the effect's,
/// `Random.shuffle` the module's.
const _members = <String, List<String>>{
  "Bits": ["and", "or", "xor", "not", "shiftLeft", "shiftRight", "countOnes"],
  "DBus": ["call"],
  "Firewall": ["replace", "remove"],
  "Go": [],
  "Hash": ["hash"],
  "Http": ["send"],
  "Log": ["write"],
  "Network": [
    "interfaces",
    "addWireGuard",
    "remove",
    "bringUp",
    "setAddresses",
    "setRoutes",
    "addRoute",
    "resolve",
  ],
  "Random": ["between", "fraction"],
  "Sqlite": ["ask"],
  "Test": ["assert", "assertEqual", "assertNotEqual"],
  "WireGuard": ["read", "change"],
};

const _preludeFunctions = {
  "expose",
  "fail",
  "finally",
  "force",
  "getOr",
  "lazy",
  "mapError",
  "orFail",
  "orRaise",
  "runState",
  "secret",
  "toOption",
  "try",
  "unreachable",
  "using",
};

/// Types that no value is written like, so `log(String)` is a signature and no
/// call.
final _builtIn = RegExp(
  r"^(?:U?Int(?:8|16|32|64)?|Float(?:32)?"
  r"|Byte|Bool|Char|String|Never|Array|Option|Result)$",
);

bool isBuiltIn(String name) => _builtIn.hasMatch(name);

const _commonVariants = {
  "None",
  "Some",
  "Ok",
  "Err",
  "Less",
  "Equal",
  "Greater",
};

/// An effect or a class of the libraries, unless the name is imported from
/// another module.
Kind? _library(String name, String? from) {
  bool known(Map<String, String> homes) =>
      homes.containsKey(name) && (from == null || from == homes[name]);
  if (known(_effects)) {
    return Kind.effect;
  }
  return known(_classes) ? Kind.class_ : null;
}

/// How surely one use of a name says what the name is.
enum Sure { oneVariable, otherwise, certain }

/// What a file, or a piece of one, tells about its top-level and imported
/// names. A piece may stand among others, in an answer: what those tell goes
/// behind what the piece says itself.
class Names {
  Names([this._around]);

  final Names? _around;
  final _declared = <String, Kind>{};
  final _imported = <String, String>{};
  final _modules = <String>{};
  final _goes = <String>{};
  final _variants = <String>{};
  final _called = <String>{};
  final _types = <String>{};
  final _seen = <String, (Kind, Sure)>{};

  void declare(String name, Kind kind) {
    if (kind == Kind.variant) {
      _variants.add(name);
    } else {
      _declared[name] = kind;
    }
  }

  void import(String name, String module) => _imported[name] = module;

  /// A module, by the name that stands before the point.
  void module(String name) => _modules.add(name);

  /// The same for a package of Go.
  void go(String name) => _goes.add(name);

  /// A name that nothing binds is called, so it is a function.
  void call(String name) => _called.add(name);

  /// A type stands here, whoever declares it. That says nothing of its kind
  /// elsewhere, only that the name is Kelp's: see [knows].
  void meet(String name) => _types.add(name);

  void see(String name, Kind kind, Sure sure) {
    final before = _seen[name];
    if (before == null || before.$2.index < sure.index) {
      _seen[name] = (kind, sure);
    }
  }

  /// Whether a capitalized name is a type, an effect or a class, if that can
  /// be known.
  Kind? of(String name) =>
      _told(name) ?? _library(name, _from(name)) ?? _used(name);

  /// The kind of a capitalized name that stands alone.
  Kind alone(String name) =>
      of(name) ??
      (_hasVariant(name) || _commonVariants.contains(name)
          ? Kind.variant
          : Kind.type);

  bool isModule(String name) =>
      _modules.contains(name) || (_around?.isModule(name) ?? false);

  bool isGo(String name) =>
      _goes.contains(name) ||
      (!_modules.contains(name) &&
          !_declared.containsKey(name) &&
          (_around?.isGo(name) ?? false));

  /// The name before a point, where [member] with a small letter follows.
  Kind qualifier(String name, String member) {
    final kind = of(name) ?? Kind.type;
    if (isGo(name) || (kind != Kind.effect && kind != Kind.class_)) {
      return Kind.module;
    }
    if (_declares(name) != null) {
      return kind;
    }
    final own = _members[name];
    if (own != null) {
      return own.contains(member) ? kind : Kind.module;
    }
    return isModule(name) && _from(name) == null ? Kind.module : kind;
  }

  /// A name with a small letter that is bound nowhere around it, if the names
  /// tell.
  Kind? bare(String name) =>
      _declares(name) ??
      (_preludeFunctions.contains(name) || _calls(name) ? Kind.function : null);

  /// Whether these names tell anything of [name], or every Kelp file knows it.
  bool knows(String name) =>
      of(name) != null ||
      bare(name) != null ||
      _hasVariant(name) ||
      _commonVariants.contains(name) ||
      _types.contains(name) ||
      isModule(name) ||
      isGo(name) ||
      isBuiltIn(name) ||
      name == "True" ||
      name == "False";

  /// What is declared here or, unless this imports it from elsewhere, around
  /// it.
  Kind? _told(String name) =>
      _declared[name] ??
      _library(name, _imported[name] ?? "") ??
      _around?._told(name);

  Kind? _declares(String name) => _declared[name] ?? _around?._declares(name);

  String? _from(String name) => _imported[name] ?? _around?._from(name);

  Kind? _used(String name) => _seen[name]?.$1 ?? _around?._used(name);

  bool _calls(String name) =>
      _called.contains(name) || (_around?._calls(name) ?? false);

  bool _hasVariant(String name) =>
      _variants.contains(name) || (_around?._hasVariant(name) ?? false);
}
