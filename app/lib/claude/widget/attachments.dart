import "dart:async";

import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/gen/desk/v1/claude.pb.dart" as pb;
import "package:desk/image/model/kept_image.dart";
import "package:desk/image/store/image_reader.dart";
import "package:desk/image/widget/thumbnail.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class Attachments extends StatelessWidget {
  const Attachments({required this.tab, required this.images, super.key});

  final String tab;
  final IList<pb.Image> images;

  void _remove(BuildContext context, int index) {
    final composer = context.state(composers, listen: false)[tab];
    final kept = images.removeAt(index);
    unawaited(
      context.fire(composerChanged, (
        tab,
        (Composer c) => c.copyWith(images: kept),
      )),
    );
    if (composer != null) {
      unawaited(
        context.fire(
          draftTyped,
          pb.SaveDraftRequest(
            tabId: tab,
            draft: pb.Draft(text: composer.field.text, images: kept),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final read = context.state(imageReader);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final (index, image) in images.indexed)
            _Attached(
              key: ValueKey(image.key),
              image: KeptImage(imageKey: image.key, read: read),
              onRemove: () => _remove(context, index),
            ),
        ],
      ),
    );
  }
}

class _Attached extends StatelessWidget {
  const _Attached({required this.image, required this.onRemove, super.key});

  final ImageProvider image;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) => Stack(
    clipBehavior: Clip.none,
    children: [
      Thumbnail(image: image, size: const Size(64, 44), radius: 6),
      Positioned(
        top: -5,
        right: -5,
        child: Tooltip(
          message: "Remove",
          child: Press(
            onTap: onRemove,
            decoration: BoxDecoration(
              color: Tone.pill.color,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SizedBox.square(
              dimension: 16,
              child: Center(
                child: Text(
                  "×",
                  style: TextStyle(
                    fontSize: 12,
                    height: 1,
                    color: Tone.soft.color,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ],
  );
}
