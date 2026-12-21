/// Whether desk hints at keyboard shortcuts: yes on a Mac; never on the phone,
/// which has none, so no ⌘, ⌥, ⌃ or Esc shows there. Set once where the form
/// is chosen (main.dart), as Tone's look is.
final class KeyHints {
  const KeyHints._();

  static var _shown = true;

  static bool get shown => _shown;

  /// The phone's form: no shortcut is hinted from here on.
  static void hide() => _shown = false;

  /// A Mac's form, as every test starts.
  static void show() => _shown = true;
}
