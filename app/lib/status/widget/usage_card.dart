import "package:collection/collection.dart";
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
    return _Card(
      children: [
        if (!known && !onlyKnown) const _Quiet("not known yet"),
        if (known) _Windows(windows: usage.windows),
        if (stopped != null && stopped.isAfter(DateTime.now()))
          _Quiet("Limit reached, resets ${stopped.weekdayTime}"),
        if (usage.said.isNotEmpty || up)
          _Foot(
            children: [
              if (usage.said.isNotEmpty) _Quiet(usage.said),
              if (up) _Checked(now.claudeCheck),
            ],
          ),
      ],
    );
  }
}

/// How much is used of the owner's plan with each other maker whose agent this
/// machine has, such as Codex: a card for each.
class PlanCards extends StatelessWidget {
  const PlanCards({super.key});

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (context.state(link) is Up)
        for (final plan in context.state(status).plans)
          _Card(
            key: ValueKey(plan.agentId),
            children: [
              if (plan.usage.known && plan.usage.windows.isNotEmpty)
                _Windows(windows: plan.usage.windows, of: plan.name)
              else
                _Quiet("${plan.name}: not known yet"),
              if (plan.usage.said.isNotEmpty)
                _Foot(children: [_Quiet(plan.usage.said)]),
            ],
          ),
    ],
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.children, super.key});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 6),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
    decoration: BoxDecoration(
      color: Tone.raised.color,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 10,
      children: children,
    ),
  );
}

/// The limits, two side by side.
class _Windows extends StatelessWidget {
  const _Windows({required this.windows, this.of});

  final List<UsageWindow> windows;

  /// Whose limits they are, where that has to be said: a limit alone is named
  /// after it, and of several the first says it.
  final String? of;

  String _name(UsageWindow window) => switch (of) {
    null => window.short,
    final of when windows.length == 1 => of,
    final of when window == windows.first => "$of ${window.short}",
    _ => window.short,
  };

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    spacing: 10,
    children: [
      for (final pair in windows.slices(2))
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            for (final window in pair)
              Expanded(
                child: _Window(
                  window: window,
                  name: _name(window),
                  ownReset: windows.sharedReset == null,
                ),
              ),
          ],
        ),
    ],
  );
}

/// One line, however narrow the sidebar.
class _Foot extends StatelessWidget {
  const _Foot({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    alignment: Alignment.centerLeft,
    child: Row(spacing: 7, children: children),
  );
}

class _Window extends StatelessWidget {
  const _Window({
    required this.window,
    required this.name,
    required this.ownReset,
  });

  final UsageWindow window;
  final String name;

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
          spacing: 4,
          children: [
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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

/// The version of Claude Code that was checked last, amber when it is not as
/// expected; how the check went is told on hover. A tap offers to show what a
/// finding would look like.
class _Checked extends StatelessWidget {
  const _Checked(this.check);

  final ClaudeCheck check;

  @override
  Widget build(BuildContext context) => Menu(
    entries: [
      MenuEntry(
        onPressed: () => context.fire(claudeNewsTried, null),
        child: const Text("Show a trial finding"),
      ),
    ],
    builder: (context, menu, _) => Press(
      onTap: () => menu.isOpen ? menu.close() : menu.open(),
      child: Tooltip(
        message: check.line(DateTime.now()),
        child: _Quiet(
          check.version.isEmpty ? "not checked" : check.version,
          tone: check.version.isEmpty || check.isAsExpected
              ? Tone.quiet
              : Tone.amber,
        ),
      ),
    ),
  );
}

class _Quiet extends StatelessWidget {
  const _Quiet(this.text, {this.tone = Tone.quiet});

  final String text;
  final Tone tone;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: TextStyle(fontSize: 11, color: tone.color));
}

extension on Usage {
  /// The plan, and when its limits reset if that is one time.
  String get said => [
    if (plan.isNotEmpty) plan.capitalized,
    if (windows.sharedReset case final shared?) "resets $shared",
  ].join(" · ");
}

extension on List<UsageWindow> {
  String? get sharedReset {
    final resets = {
      for (final window in this) window.resetsAt.time?.weekdayTime,
    };
    return resets.length == 1 ? resets.single : null;
  }
}

extension on UsageWindow {
  double get percent => utilization * 100;

  /// Two stand side by side, so only what tells them apart: "Weekly" and
  /// "Fable" for the weekly limit and the one of a model.
  String get short {
    final name = (label.isEmpty ? kind : label).replaceFirst(
      RegExp(r" limit$"),
      "",
    );
    return name.replaceFirst(RegExp("^Weekly "), "").capitalized;
  }
}

extension on String {
  String get capitalized =>
      isEmpty ? this : "${this[0].toUpperCase()}${substring(1)}";
}
