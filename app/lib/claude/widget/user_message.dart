import "package:desk/app/tone.dart";
import "package:desk/app/when.dart";
import "package:desk/claude/widget/rewind_line.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/image/model/kept_image.dart";
import "package:desk/image/store/image_reader.dart";
import "package:desk/image/widget/thumbnail.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class UserMessage extends StatelessWidget {
  const UserMessage({
    required this.item,
    required this.text,
    this.tab,
    this.compact = false,
    super.key,
  });

  final Item item;
  final String text;

  /// The tab it was sent in, when it can be gone back to from here.
  final String? tab;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final read = context.state(imageReader);
    final images = item.userImageKeys
        .map((key) => KeptImage(imageKey: key, read: read))
        .toIList();
    return compact
        ? Align(
            alignment: Alignment.centerRight,
            heightFactor: 1,
            child: _Compact(text: text, images: images),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            spacing: 4,
            children: [
              _Full(text: text, images: images),
              if (tab case final tab? when item.parentToolUseId.isEmpty)
                RewindLine(tab: tab, item: item)
              else if (item.at.time case final at?)
                Sent(at: at),
            ],
          );
  }
}

class _Full extends StatelessWidget {
  const _Full({required this.text, required this.images});

  final String text;
  final IList<KeptImage> images;

  @override
  Widget build(BuildContext context) => _Block(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        if (text.isNotEmpty) _Text(text: text),
        if (images.isNotEmpty)
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final image in images)
                Thumbnail(image: image, size: const Size(96, 64)),
            ],
          ),
      ],
    ),
  );
}

class _Compact extends StatelessWidget {
  const _Compact({required this.text, required this.images});

  final String text;
  final IList<KeptImage> images;

  @override
  Widget build(BuildContext context) => _Block(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 10,
      children: [
        Flexible(child: _Text(text: text, lines: 2)),
        if (images.isNotEmpty)
          Thumbnail(
            image: images.first,
            size: const Size.square(28),
            radius: 5,
          ),
      ],
    ),
  );
}

class _Block extends StatelessWidget {
  const _Block({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Tone.accentWash.color,
      borderRadius: BorderRadius.circular(10),
    ),
    child: child,
  );
}

class _Text extends StatelessWidget {
  const _Text({required this.text, this.lines});

  final String text;
  final int? lines;

  @override
  Widget build(BuildContext context) {
    final shown = Text(
      text,
      maxLines: lines,
      textWidthBasis: TextWidthBasis.longestLine,
      overflow: lines == null ? null : TextOverflow.ellipsis,
      style: TextStyle(fontSize: 13.5, height: 1.6, color: Tone.text.color),
    );
    // The whole message is selectable text; the pinned two-line copy is a
    // button that goes to the turn.
    return lines == null
        ? MouseRegion(cursor: SystemMouseCursors.text, child: shown)
        : shown;
  }
}
