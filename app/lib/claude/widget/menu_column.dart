import "package:desk/app/menu_entry.dart";
import "package:desk/app/tone.dart";
import "package:material_ui/material_ui.dart";

/// The columns of the settings popup: side by side, or as many as a phone has
/// room for and the others below them.
class MenuColumns extends StatelessWidget {
  const MenuColumns({required this.children, super.key});

  final List<Widget> children;

  /// What the popup has room for beside the edges of the screen.
  static double widest(BuildContext context) =>
      MediaQuery.sizeOf(context).width - 40;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(maxWidth: widest(context)),
    child: Wrap(children: children),
  );
}

/// One of the columns of the settings popup, under its title.
class MenuColumn extends StatelessWidget {
  const MenuColumn({required this.title, required this.children, super.key});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 4),
    child: IntrinsicWidth(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(9, 4, 9, 4),
            child: Text(
              title,
              style: TextStyle(fontSize: 11, color: Tone.faint.color),
            ),
          ),
          ...children,
        ],
      ),
    ),
  );
}

class MenuChoice extends StatelessWidget {
  const MenuChoice({
    required this.label,
    required this.chosen,
    required this.onPressed,
    super.key,
  });

  final String label;
  final bool chosen;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => MenuEntry(
    onPressed: onPressed,
    closeOnActivate: false,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 7,
      children: [
        Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: chosen ? Tone.accent.color : Colors.transparent,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: chosen ? Tone.text.color : Tone.soft.color,
            fontWeight: chosen ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ],
    ),
  );
}
