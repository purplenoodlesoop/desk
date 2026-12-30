import "package:desk/app/glyph.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// When a message was sent: the time today, the weekday within a week, the
/// date before that.
class Sent extends StatelessWidget {
  const Sent({required this.at, super.key});

  final DateTime at;

  @override
  Widget build(BuildContext context) => SelectionContainer.disabled(
    child: Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Text(
        at.sent(DateTime.now()),
        style: TextStyle(fontSize: 11, color: Tone.quiet.color),
      ),
    ),
  );
}

/// Under one of the owner's messages: when it was sent, the way back to before
/// it, which asks once more before it goes, and a fork from there, which leaves
/// this conversation as it is.
class RewindLine extends StatefulWidget {
  const RewindLine({required this.tab, required this.item, super.key});

  final String tab;
  final Item item;

  @override
  State<RewindLine> createState() => _RewindLineState();
}

class _RewindLineState extends State<RewindLine> {
  var _asking = false;

  void _ask({required bool asking}) => setState(() => _asking = asking);

  void _go() {
    _ask(asking: false);
    context.fire(rewound, (widget.tab, widget.item.id));
  }

  @override
  Widget build(BuildContext context) {
    final at = widget.item.at.time;
    if (_asking) {
      return SelectionContainer.disabled(
        child: Wrap(
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: Text(
                "Drop this message and all after it? Files stay as they are.",
                style: TextStyle(fontSize: 12, color: Tone.muted.color),
              ),
            ),
            _Choice(label: "Go back", tone: Tone.accent, onTap: _go),
            _Choice(
              label: "Keep",
              tone: Tone.muted,
              onTap: () => _ask(asking: false),
            ),
          ],
        ),
      );
    }
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Tooltip(
          message: "Go back to before this message",
          child: GlyphButton(
            glyph: Glyph.rewind,
            small: true,
            onTap: () => _ask(asking: true),
          ),
        ),
        const SizedBox(width: 4),
        Tooltip(
          message: "Fork from before this message",
          child: GlyphButton(
            glyph: Glyph.fork,
            small: true,
            onTap: () => context.fire(tabForked, (widget.tab, widget.item.id)),
          ),
        ),
        if (at != null) ...[const SizedBox(width: 4), Sent(at: at)],
      ],
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.tone, required this.onTap});

  final String label;
  final Tone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: tone.color,
        ),
      ),
    ),
  );
}
