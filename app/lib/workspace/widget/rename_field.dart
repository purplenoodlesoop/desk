import "dart:async";

import "package:desk/app/tone.dart";
import "package:desk/workspace/store/renaming.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class RenameField extends StatefulWidget {
  const RenameField({
    required this.name,
    required this.onRenamed,
    this.style,
    super.key,
  });

  final String name;
  final ValueChanged<String> onRenamed;
  final TextStyle? style;

  @override
  State<RenameField> createState() => _RenameFieldState();
}

class _RenameFieldState extends State<RenameField> {
  late final _field = TextEditingController(
    text: widget.name,
  )..selection = TextSelection(baseOffset: 0, extentOffset: widget.name.length);

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _done() {
    final name = _field.text.trim();
    if (name.isNotEmpty && name != widget.name) {
      widget.onRenamed(name);
    }
    unawaited(context.fire(renameEnded, null));
  }

  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      const SingleActivator(LogicalKeyboardKey.escape): () =>
          unawaited(context.fire(renameEnded, null)),
    },
    child: TextField(
      cursorOpacityAnimates: false,
      controller: _field,
      autofocus: true,
      style: widget.style,
      cursorColor: Tone.accent.color,
      decoration: const InputDecoration.collapsed(hintText: null),
      onSubmitted: (_) => _done(),
      onTapOutside: (_) => _done(),
    ),
  );
}
