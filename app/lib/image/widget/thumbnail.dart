import "dart:async";

import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/image/widget/preview.dart";
import "package:material_ui/material_ui.dart";

class Thumbnail extends StatelessWidget {
  const Thumbnail({
    required this.image,
    required this.size,
    this.radius = 7,
    super.key,
  });

  final ImageProvider image;
  final Size size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return Press(
      onTap: () => unawaited(Preview.show(context, image)),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image(
          image: ResizeImage(
            image,
            width: (size.longestSide * ratio * 2).round(),
            policy: ResizeImagePolicy.fit,
          ),
          width: size.width,
          height: size.height,
          fit: BoxFit.cover,
          gaplessPlayback: true,
          frameBuilder: (_, child, frame, synchronous) =>
              frame == null && !synchronous ? _Blank(size: size) : child,
          errorBuilder: (_, _, _) => _Blank(size: size),
        ),
      ),
    );
  }
}

class _Blank extends StatelessWidget {
  const _Blank({required this.size});

  final Size size;

  @override
  Widget build(BuildContext context) => SizedBox.fromSize(
    size: size,
    child: ColoredBox(color: Tone.box.color),
  );
}
