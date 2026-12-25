import "dart:async";

import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/status/model/claude_news.dart";
import "package:desk/status/store/claude_news.dart";
import "package:desk/status/store/status.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// What the owner is told of the Claude Code of any machine, above everything
/// else until they dismiss it.
class ClaudeNewsLines extends StatelessWidget {
  const ClaudeNewsLines({this.padding = EdgeInsets.zero, super.key});

  /// Around each line, and nothing where there is none.
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final machine
          in MachineSet.of(context)?.machines ?? [const Machine.local()])
        OnMachine(
          machine: machine,
          child: _OfMachine(machine: machine.name, padding: padding),
        ),
    ],
  );
}

class _OfMachine extends StatelessWidget {
  const _OfMachine({required this.machine, required this.padding});

  final String machine;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final news in context.state(status).claudeCheck.news)
        Padding(
          key: ValueKey(news.id),
          padding: padding,
          child: _Line(machine: machine, news: news),
        ),
    ],
  );
}

class _Line extends StatelessWidget {
  const _Line({required this.machine, required this.news});

  final String machine;
  final ClaudeNews news;

  @override
  Widget build(BuildContext context) {
    final since = news.since.time;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: Tone.amberRing.color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        spacing: 10,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 2,
              children: [
                Text(
                  news.title(machine),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Tone.bright.color,
                  ),
                ),
                Text(
                  [
                    news.body,
                    if (since != null) "Since ${since.sent(DateTime.now())}.",
                  ].join(" "),
                  style: TextStyle(fontSize: 12.5, color: Tone.soft.color),
                ),
              ],
            ),
          ),
          Press(
            onTap: () => unawaited(context.fire(claudeNewsDismissed, news.id)),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8)),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              child: Text(
                "Dismiss",
                style: TextStyle(fontSize: 12.5, color: Tone.bright.color),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
