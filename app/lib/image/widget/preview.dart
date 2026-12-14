import "package:desk/app/tone.dart";
import "package:material_ui/material_ui.dart";

class Preview extends StatelessWidget {
  const Preview({required this.image, super.key});

  final ImageProvider image;

  static Future<void> show(BuildContext context, ImageProvider image) =>
      showDialog<void>(
        context: context,
        barrierColor: Tone.ground.color.withValues(alpha: 0.8),
        builder: (_) => Preview(image: image),
      );

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Padding(
        padding: const EdgeInsets.all(48),
        child: Center(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image(
              image: ResizeImage(
                image,
                width: (screen.width * ratio).round(),
                height: (screen.height * ratio).round(),
                policy: ResizeImagePolicy.fit,
              ),
              fit: BoxFit.contain,
              gaplessPlayback: true,
            ),
          ),
        ),
      ),
    );
  }
}
