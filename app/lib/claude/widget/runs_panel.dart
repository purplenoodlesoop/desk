import "package:desk/app/motion.dart";
import "package:desk/app/press.dart";
import "package:desk/app/symbol_glyph.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/runs.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/widget/items.dart";
import "package:desk/claude/widget/run_row.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:desk/claude/widget/tab_watch.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class RunsPanel extends TabWatch<IList<Run>> {
  const RunsPanel({required super.tab, super.key});

  @override
  IList<Run> pick(IMap<String, Transcript> value) =>
      IList(value[tab]?.known?.runs ?? const <Run>[]);

  @override
  Widget show(BuildContext context, IList<Run> value) => AnimatedSize(
    duration: Motion.fold.duration,
    curve: Motion.curve,
    alignment: Alignment.bottomLeft,
    child: value.isEmpty
        ? const SizedBox(width: double.infinity)
        : _Runs(tab: tab, runs: value),
  );
}

class _Runs extends StatelessWidget {
  const _Runs({required this.tab, required this.runs});

  final String tab;
  final IList<Run> runs;

  @override
  Widget build(BuildContext context) {
    final key = "$tab/runs";
    final open = context.state(expanded).contains(key);
    final ordered = [
      ...runs.where((run) => run.live),
      ...runs.where((run) => !run.live),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: _Count(
              runs: runs,
              open: open,
              onTap: () => context.fire(expandToggled, key),
            ),
          ),
          if (open)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Tone.box.color,
                borderRadius: BorderRadius.circular(8),
              ),
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * .25,
              ),
              child: SingleChildScrollView(
                primary: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final run in ordered)
                      RunRow(key: ValueKey(run.id), tab: tab, run: run),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Count extends StatelessWidget {
  const _Count({required this.runs, required this.open, required this.onTap});

  final IList<Run> runs;
  final bool open;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final live = runs.any((run) => run.live);
    final names = runs
        .where(
          (run) =>
              run.live == live &&
              run.kind == RunKind.RUN_KIND_AGENT &&
              run.agentType.isNotEmpty,
        )
        .map((run) => run.agentType)
        .toSet();
    return Press(
      onTap: onTap,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(5)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 1),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            if (live)
              Spinner(color: Tone.accent.color, size: 12)
            else
              SymbolGlyph("✓", color: Tone.faint.color, size: 12),
            Flexible(
              child: Text(
                [
                  runs.counted,
                  if (names.isNotEmpty) names.join(", "),
                ].join(" · "),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: live ? Tone.muted.color : Tone.quiet.color,
                ),
              ),
            ),
            Chevron(open: open, color: Tone.quiet.color),
          ],
        ),
      ),
    );
  }
}
