import "package:desk/app/family.dart";
import "package:desk/app/press.dart";
import "package:desk/app/symbol_glyph.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/runs.dart";
import "package:desk/claude/store/runs.dart";
import "package:desk/claude/widget/run_output.dart";
import "package:desk/claude/widget/spinner.dart";
import "package:desk/claude/widget/ticking.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/keyboard/store/overlays.dart";
import "package:flutter/foundation.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class RunRow extends StatefulWidget {
  const RunRow({required this.tab, required this.run, super.key});

  final String tab;
  final Run run;

  @override
  State<RunRow> createState() => _RunRowState();
}

class _RunRowState extends State<RunRow> {
  var _hovered = false;

  @override
  Widget build(BuildContext context) {
    final run = widget.run;
    final key = "${widget.tab}/run/${run.id}";
    final open = run.hasOutput && context.state(expanded).contains(key);
    final faded = run.live ? 1.0 : 0.55;
    final second = run.doing.isNotEmpty ? run.doing : run.summary;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: Opacity(
        opacity: faded,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Press(
              onTap: run.hasOutput
                  ? () => context.fire(expandToggled, key)
                  : null,
              cursor: run.hasOutput
                  ? SystemMouseCursors.click
                  : MouseCursor.defer,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  spacing: 8,
                  children: [
                    SizedBox(width: 14, child: _Mark(run: run)),
                    Flexible(
                      child: Text(
                        run.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Tone.soft.color,
                        ),
                      ),
                    ),
                    Expanded(child: _Title(run: run)),
                    Flexible(
                      child: Ticking(
                        builder: (context, now) => Text(
                          run.stats(now),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Tone.quiet.color,
                          ),
                        ),
                      ),
                    ),
                    if (run.live &&
                        (_hovered ||
                            defaultTargetPlatform == TargetPlatform.android ||
                            defaultTargetPlatform == TargetPlatform.iOS))
                      _Stop(tab: widget.tab, run: run),
                  ],
                ),
              ),
            ),
            if (second.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 22, bottom: 3),
                child: Text(
                  second.replaceAll("\n", " "),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontFamily: run.doing.isNotEmpty ? Family.mono.name : null,
                    fontStyle: run.doing.isNotEmpty ? null : FontStyle.italic,
                    fontSize: 11.5,
                    color: Tone.quiet.color,
                  ),
                ),
              ),
            if (open) RunOutput(tab: widget.tab, run: run),
          ],
        ),
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({required this.run});

  final Run run;

  @override
  Widget build(BuildContext context) => switch (run.status) {
    RunStatus.RUN_STATUS_RUNNING => Spinner(color: Tone.accent.color, size: 11),
    RunStatus.RUN_STATUS_FAILED => SymbolGlyph(
      "✗",
      color: Tone.red.color,
      size: 11,
    ),
    RunStatus.RUN_STATUS_STOPPED => SymbolGlyph(
      "■",
      color: Tone.quiet.color,
      size: 9,
    ),
    RunStatus.RUN_STATUS_UNSPECIFIED || RunStatus.RUN_STATUS_COMPLETED =>
      SymbolGlyph("✓", color: Tone.quiet.color, size: 11),
  };
}

class _Title extends StatelessWidget {
  const _Title({required this.run});

  final Run run;

  @override
  Widget build(BuildContext context) => Text(
    run.title.replaceAll("\n", " "),
    maxLines: 1,
    overflow: TextOverflow.ellipsis,
    style: TextStyle(
      fontFamily: run.kind == RunKind.RUN_KIND_SHELL && run.command.isNotEmpty
          ? Family.mono.name
          : null,
      fontSize: 12,
      color: Tone.muted.color,
    ),
  );
}

class _Stop extends StatelessWidget {
  const _Stop({required this.tab, required this.run});

  final String tab;
  final Run run;

  @override
  Widget build(BuildContext context) => Press(
    onTap: () =>
        context.fire(runStopped, StopRunRequest(tabId: tab, runId: run.id)),
    decoration: BoxDecoration(
      color: Tone.field.color,
      borderRadius: BorderRadius.circular(5),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      child: Text(
        "Stop",
        style: TextStyle(fontSize: 11.5, color: Tone.muted.color),
      ),
    ),
  );
}
