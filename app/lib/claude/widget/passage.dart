import "package:desk/app/glyph.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/folder.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/marks.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// Another agent has the conversation from here on.
class AgentChangeLine extends StatelessWidget {
  const AgentChangeLine({required this.change, super.key});

  final AgentChange change;

  @override
  Widget build(BuildContext context) => _Passage(
    sign: KindMark(
      kind: change.agentId == "claude"
          ? TabKind.TAB_KIND_CLAUDE
          : TabKind.TAB_KIND_AGENT,
      color: Tone.quiet.color,
    ),
    children: [
      Flexible(child: NoteLine(text: "${change.agentName} goes on from here")),
    ],
  );
}

/// Up to here the conversation is another tab's, and the way there, for as long
/// as that tab is open. Until then both work on the same files.
class ForkOriginLine extends StatelessWidget {
  const ForkOriginLine({required this.item, required this.origin, super.key});

  final Item item;
  final ForkOrigin origin;

  @override
  Widget build(BuildContext context) {
    final open = context.select(
      workspace,
      (snapshot) => snapshot.tab(origin.tabId) != null,
    );
    final at = item.at.time?.sent(DateTime.now());
    final name = Text(
      origin.tabName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 12,
        color: open ? Tone.accent.color : Tone.quiet.color,
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        _Passage(
          sign: GlyphIcon(Glyph.fork, color: Tone.quiet.color, size: 11),
          children: [
            const NoteLine(text: "Forked from "),
            Flexible(
              child: open
                  ? Press(
                      onTap: () => context.fire(tabRevealed, origin.tabId),
                      child: name,
                    )
                  : name,
            ),
            if (at != null) NoteLine(text: ", $at"),
          ],
        ),
        if (open)
          NoteLine(
            text:
                "Both tabs work in ${origin.folder.abbreviated}: what one "
                "changes on disk, the other finds changed.",
          ),
      ],
    );
  }
}

/// A quiet line across the conversation, where it changes hands.
class _Passage extends StatelessWidget {
  const _Passage({required this.sign, required this.children});

  final Widget sign;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => Row(
      spacing: 10,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(maxWidth: constraints.maxWidth - 30),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [sign, const SizedBox(width: 7), ...children],
          ),
        ),
        Expanded(child: Container(height: 1, color: Tone.rule.color)),
      ],
    ),
  );
}
