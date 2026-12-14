import "package:desk/app/family.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/composer.dart";
import "package:material_ui/material_ui.dart";

class Suggestions extends StatelessWidget {
  const Suggestions({
    required this.tab,
    required this.composer,
    required this.commands,
    super.key,
  });

  final String tab;
  final Composer composer;
  final List<String> commands;

  @override
  Widget build(BuildContext context) {
    final matches = composer.slashMatches(commands);
    if (matches.isEmpty) {
      return const SizedBox.shrink();
    }
    final pick = composer.pick.clamp(0, matches.length - 1);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, command) in matches.indexed)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: index == pick ? Tone.box.color : null,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                command,
                style: TextStyle(
                  fontFamily: Family.mono.name,
                  fontSize: 12,
                  color: index == pick ? Tone.bright.color : Tone.muted.color,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
