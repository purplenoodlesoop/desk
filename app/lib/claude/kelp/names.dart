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

/// How surely one use of a name says what the name is.
enum Sure { oneVariable, otherwise, certain }

/// What a file, or a piece of one, tells about its top-level and imported
/// names.
class Names {
  final declared = <String, Kind>{};
  final imported = <String, String>{};
  final modules = <String>{};
  final goes = <String>{};

  /// Names that nothing binds and that are called somewhere, so they are
  /// functions.
  final called = <String>{};
  final _seen = <String, (Kind, Sure)>{};

  void see(String name, Kind kind, Sure sure) {
    final before = _seen[name];
    if (before == null || before.$2.index < sure.index) {
      _seen[name] = (kind, sure);
    }
  }

  /// Whether a capitalized name is a type, an effect or a class, if that can
  /// be known.
  Kind? of(String name) {
    final own = declared[name];
    if (own != null) {
      return own;
    }
    final from = imported[name];
    bool known(Map<String, String> homes) =>
        homes.containsKey(name) && (from == null || from == homes[name]);
    if (known(_effects)) {
      return Kind.effect;
    }
    return known(_classes) ? Kind.class_ : _seen[name]?.$1;
  }

  Kind alone(String name) => of(name) ?? Kind.type;

  /// The name before a point, where [member] with a small letter follows.
  Kind qualifier(String name, String member) {
    final kind = of(name) ?? Kind.type;
    if (goes.contains(name) || (kind != Kind.effect && kind != Kind.class_)) {
      return Kind.module;
    }
    if (declared.containsKey(name)) {
      return kind;
    }
    final own = _members[name];
    if (own != null) {
      return own.contains(member) ? kind : Kind.module;
    }
    return modules.contains(name) && !imported.containsKey(name)
        ? Kind.module
        : kind;
  }

  /// A name with a small letter that is bound nowhere around it.
  Kind? bare(String name) =>
      declared[name] ??
      (_preludeFunctions.contains(name) ? Kind.function : null);
}
