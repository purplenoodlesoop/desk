import "package:re_highlight/re_highlight.dart";

/// Kelp (https://kelp.love), which the highlighter does not come with.
final langKelp = Mode(
  name: "Kelp",
  keywords: const {
    "keyword": [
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
    ],
  },
  contains: [
    Mode(scope: "comment", begin: r"//", end: r"$"),
    _text(r'"""', r'"""'),
    _text('"', '"'),
    Mode(scope: "string", begin: r"'(?:\\.|[^'\\])'"),
    ..._words,
  ],
);

/// `"${count} left"`: what stands in the braces is code again.
Mode _text(String begin, String end) => Mode(
  scope: "string",
  begin: begin,
  end: end,
  contains: [
    Mode(begin: r"\\."),
    Mode(
      scope: "template-variable",
      begin: r"\$\{",
      end: r"\}",
      contains: _words,
    ),
  ],
);

final _words = [
  Mode(scope: "number", begin: r"\b(?:0x[0-9A-Fa-f_]+|\d[\d_]*(?:\.\d+)?)\b"),
  Mode(scope: "type", begin: r"\b_*[A-Z][A-Za-z0-9_]*"),
  Mode(
    scope: "title.function_",
    begin: r"\b(?!(?:if|match|fn|abort)\b)_*[a-z][A-Za-z0-9_]*(?=[(\[])",
  ),
  Mode(scope: "operator", begin: r"->|\|>|\.\.\."),
];
