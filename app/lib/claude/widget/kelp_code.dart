import "package:desk/app/tone.dart";
import "package:desk/claude/kelp/kind.dart";
import "package:desk/claude/kelp/pieces.dart";
import "package:material_ui/material_ui.dart";

/// Kelp (https://kelp.love) as coloured text. Its own reader says what each
/// name is, which no set of patterns can.
TextSpan kelpCode(String code) {
  final spans = <TextSpan>[];
  var at = 0;
  for (final (:kind, :start, :end) in kelpPieces(code)) {
    if (at < start) {
      spans.add(TextSpan(text: code.substring(at, start)));
    }
    spans.add(TextSpan(text: code.substring(start, end), style: _style(kind)));
    at = end;
  }
  if (at < code.length) {
    spans.add(TextSpan(text: code.substring(at)));
  }
  return TextSpan(children: spans);
}

/// What a function can touch is what one reads Kelp for, so effects are the
/// only warm names, and a little bolder. Names of values stay close to plain
/// text; brackets and signs stand back.
TextStyle? _style(Kind kind) => switch (kind) {
  Kind.plain || Kind.local => null,
  Kind.keyword => _ink(Tone.codeKeyword),
  Kind.operator_ || Kind.doc => _ink(Tone.muted),
  Kind.punctuation || Kind.comment => _ink(Tone.quiet),
  Kind.number || Kind.literal || Kind.constant => _ink(Tone.codeValue),
  Kind.character || Kind.string || Kind.external_ => _ink(Tone.codeString),
  Kind.escape => _ink(Tone.codeEscape),
  Kind.interpolation => _ink(Tone.bright),
  Kind.type => _ink(Tone.codeType),
  Kind.typeVariable => _ink(
    Tone.codeVariable,
  ).copyWith(fontStyle: FontStyle.italic),
  Kind.effect => _ink(Tone.codeEffect).copyWith(fontWeight: FontWeight.w500),
  Kind.class_ => _ink(Tone.codeClass),
  Kind.module => _ink(Tone.codeModule),
  Kind.variant => _ink(Tone.codeVariant),
  Kind.declaration => _ink(Tone.codeName).copyWith(fontWeight: FontWeight.w500),
  Kind.function => _ink(Tone.codeName),
  Kind.parameter => _ink(Tone.codeParameter),
  Kind.field => _ink(Tone.codeField),
};

TextStyle _ink(Tone tone) => TextStyle(color: tone.color);
