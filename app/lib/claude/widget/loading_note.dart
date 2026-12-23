import "dart:async";

import "package:desk/app/tone.dart";
import "package:material_ui/material_ui.dart";

/// What a tab says while its conversation is not there: that it is loading,
/// once that takes long enough to wonder, or that it could not be loaded.
class LoadingNote extends StatefulWidget {
  const LoadingNote({required this.failed, super.key});

  final bool failed;

  static const patience = Duration(milliseconds: 300);

  @override
  State<LoadingNote> createState() => _LoadingNoteState();
}

class _LoadingNoteState extends State<LoadingNote> {
  late final Timer _wait;
  var _late = false;

  @override
  void initState() {
    super.initState();
    _wait = Timer(LoadingNote.patience, () => setState(() => _late = true));
  }

  @override
  void dispose() {
    _wait.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      widget.failed
          ? "Couldn't load this conversation. Trying again…"
          : (_late ? "Loading…" : ""),
      style: TextStyle(fontSize: 13, color: Tone.quiet.color),
    ),
  );
}
