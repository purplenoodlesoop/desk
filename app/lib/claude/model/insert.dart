import "package:material_ui/material_ui.dart";

extension Insert on TextEditingController {
  void insert(String text) {
    final at = selection.isValid
        ? selection
        : TextSelection.collapsed(offset: this.text.length);
    value = TextEditingValue(
      text: this.text.replaceRange(at.start, at.end, text),
      selection: TextSelection.collapsed(offset: at.start + text.length),
    );
  }
}

extension MediaOfPath on String {
  String? get mediaType => switch (split(".").last.toLowerCase()) {
    "png" => "image/png",
    "jpg" || "jpeg" => "image/jpeg",
    "gif" => "image/gif",
    "webp" => "image/webp",
    _ => null,
  };
}
