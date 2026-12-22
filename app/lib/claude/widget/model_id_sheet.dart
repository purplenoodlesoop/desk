import "package:desk/app/tone.dart";
import "package:material_ui/material_ui.dart";

/// Asks for a model by its id, for one Claude Code does not list yet (a new
/// release works by its id, `claude-opus-5-6`, before the list names it).
Future<String?> askModelId(BuildContext context) => showDialog<String>(
  context: context,
  builder: (dialog) => const _ModelIdDialog(),
);

class _ModelIdDialog extends StatefulWidget {
  const _ModelIdDialog();

  @override
  State<_ModelIdDialog> createState() => _ModelIdDialogState();
}

class _ModelIdDialogState extends State<_ModelIdDialog> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _use() {
    final id = _field.text.trim();
    Navigator.of(context).pop(id.isEmpty ? null : id);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    backgroundColor: Tone.sheet.color,
    title: const Text("Model by id", style: TextStyle(fontSize: 15)),
    content: TextField(
      controller: _field,
      autofocus: true,
      autocorrect: false,
      enableSuggestions: false,
      style: TextStyle(fontSize: 13.5, color: Tone.text.color),
      cursorColor: Tone.accent.color,
      decoration: InputDecoration(
        hintText: "claude-opus-5-6",
        hintStyle: TextStyle(color: Tone.quiet.color),
      ),
      onSubmitted: (_) => _use(),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.of(context).pop(),
        child: const Text("Cancel"),
      ),
      TextButton(onPressed: _use, child: const Text("Use")),
    ],
  );
}
