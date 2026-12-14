import "package:desk/app/motion.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:material_ui/material_ui.dart";

class Disclosure extends StatelessWidget {
  const Disclosure({required this.open, this.onTap, super.key});

  final bool open;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(5)),
    child: SizedBox(
      width: 16,
      height: 20,
      child: Center(
        child: AnimatedRotation(
          turns: open ? 0.25 : 0,
          duration: Motion.fold.duration,
          curve: Motion.curve,
          child: CustomPaint(
            size: const Size(7, 7),
            painter: _Triangle(Tone.quiet.color),
          ),
        ),
      ),
    ),
  );
}

class _Triangle extends CustomPainter {
  const _Triangle(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
    Path()
      ..moveTo(size.width * 0.2, 0)
      ..lineTo(size.width * 0.95, size.height / 2)
      ..lineTo(size.width * 0.2, size.height)
      ..close(),
    Paint()..color = color,
  );

  @override
  bool shouldRepaint(_Triangle old) => old.color != color;
}
