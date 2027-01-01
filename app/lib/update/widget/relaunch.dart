import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/update/store/updating.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";
import "package:molt/molt.dart";

class RelaunchNotice extends StatelessWidget {
  const RelaunchNotice({super.key});

  @override
  Widget build(BuildContext context) => !updatesItself
      ? const SizedBox.shrink()
      : switch (context.state(update)) {
          Available() => Press(
            onTap: () => context
              ..fire(updateTapped, null)
              ..fire(updateWanted, null),
            child: const _Line("Relaunch to update"),
          ),
          Fetching(:final progress) => _Line(
            "Downloading the update, ${(progress * 100).round()} %",
          ),
          Installing() => _Line(
            context.state(relaunchWait) ?? "Installing the update…",
          ),
          Failed(:final error) when context.state(tapped) => _Line(
            "The update was not installed: $error",
          ),
          Current() || Failed() => const SizedBox.shrink(),
        };
}

class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
    child: Row(
      spacing: 8,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: Tone.accent.color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: 12, color: Tone.soft.color),
          ),
        ),
      ],
    ),
  );
}
