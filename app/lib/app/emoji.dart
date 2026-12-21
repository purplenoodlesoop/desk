import "package:material_ui/material_ui.dart";

/// Text whose emoji keep their colour. Symbols such as ✡ have a plain glyph
/// in the symbols font desk falls back to, which is chosen before the system's
/// colour emoji; a symbol written as emoji (followed by U+FE0F) is drawn from
/// Apple Color Emoji instead.
TextSpan emojiSpan(String text) {
  final runs = <TextSpan>[];
  final plain = StringBuffer();
  void flush() {
    if (plain.isNotEmpty) {
      runs.add(TextSpan(text: plain.toString()));
      plain.clear();
    }
  }

  for (final cluster in text.characters) {
    if (cluster.contains(_emojiPresentation)) {
      flush();
      runs.add(TextSpan(text: cluster, style: _emoji));
    } else {
      plain.write(cluster);
    }
  }
  flush();
  return runs.length == 1 ? runs.single : TextSpan(children: runs);
}

const _emojiPresentation = "\u{FE0F}";

const _emoji = TextStyle(
  fontFamily: "Apple Color Emoji",
  fontFamilyFallback: [],
);

/// The family the phone loads the Mac's own emoji font under; where it is
/// missing, text falls back to the system's emoji.
const appleEmoji = "Apple Color Emoji";
