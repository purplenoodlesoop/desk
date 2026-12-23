import "package:desk/app/family.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/kelp/names.dart";
import "package:desk/claude/widget/kelp_code.dart";
import "package:material_ui/material_ui.dart";
import "package:re_highlight/languages/all.dart";
import "package:re_highlight/re_highlight.dart";

/// A fenced block of code, coloured when its fence names a known language.
class CodeBlock extends StatefulWidget {
  const CodeBlock({
    required this.code,
    this.language = "",
    this.around,
    super.key,
  });

  final String code;
  final String language;

  /// What the Kelp blocks of the same answer tell of names.
  final Names? around;

  @override
  State<CodeBlock> createState() => _CodeBlockState();
}

class _CodeBlockState extends State<CodeBlock> {
  late TextSpan _shown = _coloured();

  @override
  void didUpdateWidget(CodeBlock old) {
    super.didUpdateWidget(old);
    if (old.code != widget.code ||
        old.language != widget.language ||
        old.around != widget.around) {
      _shown = _coloured();
    }
  }

  TextSpan _coloured() =>
      coloured(widget.code, widget.language, around: widget.around);

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    margin: const EdgeInsets.symmetric(vertical: 4),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: Tone.box.color,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text.rich(
      _shown,
      style: TextStyle(
        fontFamily: Family.mono.name,
        fontSize: 12,
        height: 1.6,
        color: Tone.soft.color,
      ),
    ),
  );
}

final _highlight = Highlight()..registerLanguages(builtinAllLanguages);

/// The code as coloured text, or as it is when its language is not known.
TextSpan coloured(String code, String language, {Names? around}) {
  final name = language.trim().split(RegExp(r"[\s{,:]")).first.toLowerCase();
  if (name == "kelp") {
    return kelpCode(code, around: around);
  }
  if (name.isEmpty || _highlight.getLanguage(name) == null) {
    return TextSpan(text: code);
  }
  final renderer = TextSpanRenderer(null, _theme());
  _highlight.highlight(code: code, language: name).render(renderer);
  return renderer.span ?? TextSpan(text: code);
}

Map<String, TextStyle> _theme() {
  TextStyle ink(Tone tone) => TextStyle(color: tone.color);
  return {
    for (final (tone, scopes) in [
      (
        Tone.codeKeyword,
        [
          "keyword",
          "operator",
          "doctag",
          "selector-tag",
          "template-tag",
          "variable.language_",
        ],
      ),
      (Tone.codeString, ["string", "regexp", "addition", "char.escape_"]),
      (
        Tone.codeName,
        [
          "title",
          "title.function_",
          "title.function_.invoke__",
          "section",
          "name",
          "attr",
          "attribute",
          "property",
          "selector-id",
          "selector-class",
        ],
      ),
      (
        Tone.codeType,
        ["type", "built_in", "title.class_", "title.class_.inherited__"],
      ),
      (
        Tone.codeValue,
        [
          "number",
          "literal",
          "symbol",
          "bullet",
          "meta",
          "variable",
          "variable.constant_",
          "template-variable",
          "link",
        ],
      ),
      (Tone.removed, ["deletion"]),
      (Tone.quiet, ["comment", "quote"]),
    ])
      for (final scope in scopes) scope: ink(tone),
  };
}
