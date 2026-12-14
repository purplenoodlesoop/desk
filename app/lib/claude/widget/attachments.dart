import "dart:async";
import "dart:typed_data";

import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/gen/desk/v1/claude.pb.dart" as pb;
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
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final (index, image) in images.indexed)
          Press(
            onTap: () => _remove(context, index),
            child: Tooltip(
              message: "Remove",
              child: ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.memory(
                  Uint8List.fromList(image.data),
                  width: 44,
                  height: 44,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => SizedBox(
                    width: 44,
                    height: 44,
                    child: ColoredBox(color: Tone.box.color),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
