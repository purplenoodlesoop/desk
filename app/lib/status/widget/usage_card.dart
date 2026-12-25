import "dart:async";

import "package:desk/app/menu.dart";
import "package:desk/app/menu_entry.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/status/model/claude_news.dart";
import "package:desk/status/store/claude_news.dart";
import "package:desk/status/store/status.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class UsageCard extends StatelessWidget {
  const UsageCard({this.onlyKnown = false, super.key});

  /// Shows nothing at all where the machine reports no limits (an agent with
  /// none, such as Kiro), rather than "not known yet": the phone's form.
  final bool onlyKnown;

  @override
  Widget build(BuildContext context) {
    final up = context.state(link) is Up;
    final now = up ? context.state(status) : StatusSnapshot();
    final usage = now.usage;
    final known = usage.known && usage.windows.isNotEmpty;
    if (onlyKnown && !known && !now.hasClaudeCheck()) {
      return const SizedBox.shrink();
    }
    final stopped = usage.sendsStoppedUntil.time;
    final resets = {
      for (final window in usage.windows) window.resetsAt.time?.weekdayTime,
    };
    final shared = resets.length == 1 ? resets.single : null;
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Tone.raised.color,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 10,
        children: [
          if (!known && !onlyKnown) const _Quiet("not known yet"),
          if (known)
            for (final window in usage.windows)
              _Window(window: window, ownReset: shared == null),
          if (stopped != null && stopped.isAfter(DateTime.now()))
            _Quiet("Limit reached, resets ${stopped.weekdayTime}"),
          if (usage.plan.isNotEmpty || shared != null)
            _Quiet(
              [
                if (usage.plan.isNotEmpty) usage.plan.capitalized,
                if (shared != null) "resets $shared",
              ].join(" · "),
            ),
          if (up) _Checked(now.claudeCheck.line(DateTime.now())),
        ],
      ),
    );
  }
}

class _Window extends StatelessWidget {
  const _Window({required this.window, required this.ownReset});

  final UsageWindow window;

  /// Whether this window shows its own reset: only when the windows reset at
  /// different times; a shared reset is shown once under all of them.
  final bool ownReset;

  @override
  Widget build(BuildContext context) {
    final percent = window.percent;
    final reached = window.status == LimitStatus.LIMIT_STATUS_REACHED;
    final fill = reached ? Tone.red.color : Tone.muted.color;
    final resets = window.resetsAt.time;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 5,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Expanded(
              child: Text(
                window.label.isEmpty ? window.kind : window.label,
                style: TextStyle(fontSize: 12, color: Tone.soft.color),
              ),
            ),
            Text(
              "${percent.round()}%",
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Tone.bright.color,
              ),
            ),
          ],
        ),
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: SizedBox(
            height: 4,
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0, 1),
              backgroundColor: Tone.edge.color,
              color: fill,
            ),
          ),
        ),
        if (resets != null && (ownReset || reached))
          _Quiet(
            reached
                ? "Limit reached, resets ${resets.weekdayTime}"
                : "resets ${resets.weekdayTime}",
          ),
      ],
    );
  }
}

/// The last check of Claude Code. A tap offers to show what a finding would
/// look like.
class _Checked extends StatelessWidget {
  const _Checked(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Menu(
    entries: [
      MenuEntry(
        onPressed: () => unawaited(context.fire(claudeNewsTried, null)),
        child: const Text("Show a trial finding"),
      ),
    ],
    builder: (context, menu, _) => Press(
      onTap: () => menu.isOpen ? menu.close() : menu.open(),
      child: _Quiet(text),
    ),
  );
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 11, color: Tone.quiet.color));
}

extension on UsageWindow {
  double get percent => utilization * 100;
}

extension on String {
  String get capitalized =>
      isEmpty ? this : "${this[0].toUpperCase()}${substring(1)}";
}
