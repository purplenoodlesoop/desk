import "dart:convert";

import "package:desk/app/family.dart";
import "package:desk/app/motion.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/agent_activity.dart";
import "package:desk/claude/model/threads.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/agent_progress.dart";
import "package:desk/claude/widget/diff_text.dart";
import "package:desk/claude/widget/item_view.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class ToolCallView extends StatelessWidget {
  const ToolCallView({
    required this.tab,
    required this.call,
    required this.family,
    super.key,
  });

  final String tab;
  final ToolCall call;
  final IList<Item> family;

  @override
  Widget build(BuildContext context) => call.diff.isNotEmpty
      ? _DiffBox(tab: tab, call: call)
      : call.name == "Agent" || call.name == "Task"
      ? Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Call(tab: tab, call: call, family: family),
            AgentProgress(tab: tab, call: call),
          ],
        )
      : _Call(tab: tab, call: call, family: family);
}

class _Call extends StatelessWidget {
  const _Call({required this.tab, required this.call, required this.family});

  final String tab;
  final ToolCall call;
  final IList<Item> family;

  @override
  Widget build(BuildContext context) => Folded(
    foldKey: "$tab/${call.toolUseId}",
    label: switch (call.agentEvent) {
      final event? => "Subagent · ${event.name} · ${event.action}",
      null => "${call.name}  ${call.summary}",
    },
    mono: true,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        if (call.trimmed) _Inside(tab: tab, call: call),
        if (call.inputJson.isNotEmpty) _Mono(text: call.inputJson.pretty),
        if (call.result.isNotEmpty)
          _Mono(text: call.isError ? "error: ${call.result}" : call.result),
        for (final child in family)
          if (child.parentToolUseId == call.toolUseId)
            ItemView(tab: tab, item: child, family: family),
      ],
    ),
  );
}

/// The place of a trimmed call's input and result until they are here: asked
/// for when the call is opened.
class _Inside extends StatefulWidget {
  const _Inside({required this.tab, required this.call});

  final String tab;
  final ToolCall call;

  @override
  State<_Inside> createState() => _InsideState();
}

class _InsideState extends State<_Inside> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.fire(insideWanted, (widget.tab, widget.call.toolUseId));
      }
    });
  }

  @override
  Widget build(BuildContext context) => const _Mono(text: "Loading…");
}

class _DiffBox extends StatelessWidget {
  const _DiffBox({required this.tab, required this.call});

  final String tab;
  final ToolCall call;

  @override
  Widget build(BuildContext context) {
    final key = "$tab/${call.toolUseId}/folded";
    final open = !context.state(expanded).contains(key);
    final (added, removed) = call.diff.diffCounts;
    final mono = TextStyle(fontFamily: Family.mono.name, fontSize: 12);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: Tone.box.color,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Press(
            onTap: () => context.fire(expandToggled, key),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Row(
                spacing: 10,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 6,
                    children: [
                      Chevron(open: open, color: Tone.soft.color),
                      Text(
                        call.name,
                        style: mono.copyWith(color: Tone.soft.color),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Text(
                      call.summary,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: mono.copyWith(color: Tone.muted.color),
                    ),
                  ),
                  Text(
                    "+$added",
                    style: mono.copyWith(color: Tone.added.color),
                  ),
                  Text(
                    "−$removed",
                    style: mono.copyWith(color: Tone.removed.color),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: Motion.fold.duration,
            curve: Motion.curve,
            alignment: Alignment.topCenter,
            child: open
                ? Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: DiffText(diff: call.diff),
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

class _Mono extends StatelessWidget {
  const _Mono({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: TextStyle(
      fontFamily: Family.mono.name,
      fontSize: 11.5,
      height: 1.6,
      color: Tone.muted.color,
    ),
  );
}

extension on String {
  String get pretty {
    try {
      return const JsonEncoder.withIndent("  ").convert(jsonDecode(this));
    } on FormatException {
      return this;
    }
  }
}
