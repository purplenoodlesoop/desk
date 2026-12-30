import "package:desk/app/glyph.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composing.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/image/model/kept_image.dart";
import "package:desk/image/store/image_reader.dart";
import "package:desk/image/widget/thumbnail.dart";
import "package:desk/keyboard/model/key_hints.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class QueueRows extends StatelessWidget {
  const QueueRows({
    required this.tab,
    required this.queue,
    required this.steers,
    super.key,
  });

  final String tab;
  final List<QueuedMessage> queue;
  final bool steers;

  @override
  Widget build(BuildContext context) => ReorderableListView(
    shrinkWrap: true,
    buildDefaultDragHandles: false,
    proxyDecorator: (child, _, _) => child,
    physics: const NeverScrollableScrollPhysics(),
    onReorderItem: (from, to) {
      final ids = queue.map((message) => message.id).toIList();
      context.fire(
        queuedReordered,
        ReorderQueuedRequest(
          tabId: tab,
          queuedIds: ids.removeAt(from).insert(to, ids[from]),
        ),
      );
    },
    children: [
      for (final (index, message) in queue.indexed)
        ReorderableDragStartListener(
          key: ValueKey(message.id),
          index: index,
          child: _Row(tab: tab, message: message, steers: steers),
        ),
    ],
  );
}

class _Row extends StatelessWidget {
  const _Row({required this.tab, required this.message, required this.steers});

  final String tab;
  final QueuedMessage message;
  final bool steers;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 6),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
    decoration: BoxDecoration(
      color: Tone.well.color,
      borderRadius: BorderRadius.circular(8),
    ),
    foregroundDecoration: BoxDecoration(
      borderRadius: BorderRadius.circular(8),
      border: Border.all(color: Tone.rule.color),
    ),
    child: Row(
      spacing: 8,
      children: [
        Text("Queued", style: TextStyle(fontSize: 12, color: Tone.quiet.color)),
        for (final image in message.images)
          Thumbnail(
            image: KeptImage(
              imageKey: image.key,
              read: context.state(imageReader),
            ),
            size: const Size.square(20),
            radius: 4,
          ),
        Expanded(
          child: Press(
            onTap: () => context.fire(queuedPicked, (tab, message)),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(5)),
            child: Text(
              message.text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12, color: Tone.soft.color),
            ),
          ),
        ),
        if (steers)
          Press(
            onTap: () => context.fire(queuedSteered, (tab, message)),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(5)),
            child: Text(
              KeyHints.shown ? "⌥↩ steer now" : "Steer now",
              style: TextStyle(fontSize: 12, color: Tone.quiet.color),
            ),
          ),
        Tooltip(
          message: "Take it out of the queue",
          child: GlyphButton(
            glyph: Glyph.close,
            small: true,
            onTap: () => context.fire(
              queuedDropped,
              DropQueuedRequest(tabId: tab, queuedId: message.id),
            ),
          ),
        ),
      ],
    ),
  );
}
