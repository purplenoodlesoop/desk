import "dart:convert";
import "dart:io";

import "package:desk/claude/kelp/kind.dart";
import "package:desk/claude/kelp/pieces.dart";
import "package:flutter_test/flutter_test.dart";

/// The kinds as Kelp's compiler calls them.
const _names = {
  Kind.plain: "",
  Kind.operator_: "operator",
  Kind.external_: "external",
  Kind.typeVariable: "typevar",
  Kind.class_: "class",
};

/// What a name is in its file, and what it may be taken for in a piece that
/// cannot tell: `doc/highlighting.md` of
/// https://github.com/purplenoodlesoop/kelp lists these exceptions.
const _untold = {
  "parameter": ["local", "function"],
  "local": ["function"],
  "constant": ["local"],
  "function": ["local"],
  "effect": ["module"],
  "class": ["module", "effect"],
  "module": ["effect", "class"],
  "variant": ["constant", "function"],
};

/// `noise()` and `save(User)` are declarations in their file and look like a
/// call; `(a, b) -> a` and `(Some(a)) -> a` are arms there and look like a
/// lambda.
final _twoWays = RegExp(
  r"^_*[a-z]\w*\((?:[A-Z]\w*)?\)$"
  r"|^\((?:[a-z]\w*(?:, [a-z]\w*)*|[A-Z]\w*\([a-z]\w*\))\) ->",
);

/// A name out of a signature stands alone without what declares it, and the
/// type `(k, v)` looks like two values.
bool _alone(Object? what, String told, String taken, String source) {
  const kinds = ["type", "effect", "class"];
  return const ["type", "requirement"].contains(what) &&
      (kinds.contains(told) && kinds.contains(taken) ||
          _pair.hasMatch(source) && what == "type");
}

final _pair = RegExp(r"^\(\w+(?:, \w+)+\)$");

/// The kind of every character.
List<String> _kinds(String source) {
  final kinds = List.filled(source.length, "");
  for (final (:kind, :start, :end) in kelpPieces(source)) {
    kinds.fillRange(start, end, _names[kind] ?? kind.name);
  }
  return kinds;
}

/// Every name and sign with its kind, for what is short enough to read.
String _told(String source) => [
  for (final (:kind, :start, :end) in kelpPieces(source))
    if (kind != Kind.punctuation)
      "${source.substring(start, end)}:${_names[kind] ?? kind.name}",
].join(" ");

void main() {
  test("a file of Kelp and pieces of files have the kinds that the compiler "
      "gives them", () {
    // Written by Kelp's compiler: `go test ./internal/highlight -update` in
    // its repository writes `website/test/samples.jsonl`, and this is a part
    // of it. With `-cuts <file>` it writes every file and every piece.
    final path =
        Platform.environment["KELP_SAMPLES"] ?? "test/fixtures/kelp.jsonl";
    final wrong = <String>{};
    for (final line in File(path).readAsLinesSync()) {
      final sample = jsonDecode(line) as Map<String, dynamic>;
      final runs = (sample["runs"] as List<dynamic>).cast<String>();
      final told = <String>[];
      final text = StringBuffer();
      for (var at = 0; at < runs.length; at += 2) {
        told.addAll(List.filled(runs[at + 1].length, runs[at]));
        text.write(runs[at + 1]);
      }
      final source = text.toString();
      final taken = _kinds(source);
      for (final name in RegExp(r"\w+|[^\w]").allMatches(source)) {
        for (var at = name.start; at < name.end; at += 1) {
          final excused =
              sample["what"] != "file" &&
              ((_untold[told[at]]?.contains(taken[at]) ?? false) ||
                  _twoWays.hasMatch(source) ||
                  "${sample["what"]}".startsWith("elided") &&
                      told[at] == "local" &&
                      taken[at] == "parameter" ||
                  _alone(sample["what"], told[at], taken[at], source));
          if (told[at] != taken[at] && !excused) {
            wrong.add(
              "${sample["from"]}: ${name[0]} is ${told[at]}, not ${taken[at]}",
            );
          }
        }
      }
    }
    expect(wrong, isEmpty);
  });

  test("a piece that only a text has is read as what it is", () {
    for (final (source, want) in [
      ("Order", "Order:type"),
      ("Go", "Go:effect"),
      ("None", "None:variant"),
      ("Option<Order>", "Option:type Order:type"),
      ("Fail<String>", "Fail:effect String:type"),
      ("Show<a>", "Show:class a:typevar"),
      ("with", "with:keyword"),
      ("with(x)", "with:function x:local"),
      ("with open(x)", "with:keyword open:function x:local"),
      (
        "with folder = File.temporary()",
        "with:keyword folder:local =:operator File:module temporary:function",
      ),
      (
        "with (a, _) = open()\nJobs.with(a)",
        "with:keyword a:local =:operator open:function Jobs:module "
            "with:function a:local",
      ),
      (
        "with Map<String, Int> m = open()",
        "with:keyword Map:type String:type Int:type m:local =:operator "
            "open:function",
      ),
      (
        "f(Int with) { with(with) }",
        "f:declaration Int:type with:parameter with:parameter with:parameter",
      ),
      ("[Orders, Go]", "Orders:effect Go:effect"),
      ("(order) -> ...", "order:parameter ->:operator ...:operator"),
      (
        "Order pay[Orders, Show<a>, r](String id)",
        "Order:type pay:declaration Orders:effect Show:class a:typevar "
            "r:typevar String:type id:parameter",
      ),
      (
        r'say("${count(1)}\n")',
        r'say:function ":string ${:interpolation count:function 1:number '
            r'}:interpolation \n:escape ":string',
      ),
    ]) {
      expect(_told(source), want, reason: source);
    }
  });

  test("a piece of an answer knows what its blocks declare", () {
    final names = kelpNames(["effect Orders {\n  save(Order order)\n}"]);
    String told(String source) =>
        [for (final piece in kelpPieces(source, around: names)) piece.kind.name]
            .join(" ");
    expect(told("Orders"), "effect");
    expect(told("Orders.save"), "effect punctuation function");
    expect(told("type Orders"), "keyword type");
    for (final (source, kelp) in [
      ("Orders", true),
      ("Orders.save(order)", true),
      ("Fail<String>", true),
      ("Order", true),
      ("Map<String, Order>", true),
      ("match", true),
      ("with", true),
      ("with open(x)", true),
      ("order", false),
      ("git push", false),
      ("Main.kelp", false),
      ("lib/effect/a.dart", false),
      ("Widget", false),
    ]) {
      expect(isKelp(source, names), kelp, reason: source);
    }
  });

  test("any text is read to its end", () {
    for (final source in [
      "",
      "'",
      r'"${',
      r'"${"' * 200,
      "((((",
      "}}}}",
      "a b c : ; # `",
      "type",
      "import",
      "é ∀ 😀",
    ]) {
      var at = 0;
      for (final (kind: _, :start, :end) in kelpPieces(source)) {
        expect(start, greaterThanOrEqualTo(at), reason: source);
        at = end;
      }
      expect(at, lessThanOrEqualTo(source.length), reason: source);
    }
  });
}
