import "dart:async";
import "dart:convert";
import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/model/insert.dart";
import "package:desk/claude/model/outgoing.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/sending.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart" as pb;
import "package:desk/link/model/failure.dart";
import "package:desk/link/model/fault.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/store/remote.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter/services.dart";
import "package:pasteboard/pasteboard.dart";

final submitted = Event<(String, bool)>(debugLabel: "submitted");
final pasted = Event<(String, bool)>(debugLabel: "pasted");
final dropped = Event<(String, IList<String>)>(debugLabel: "dropped");
final recalled = Event<(String, int)>(debugLabel: "recalled");
final queuedPicked = Event<(String, pb.QueuedMessage)>(
  debugLabel: "queuedPicked",
);

final composing = Store<bool>.accum((ctx) {
  Future<void> change(String tab, Composer Function(Composer) how) =>
      composerChanged(ctx, (tab, how));

  Future<void> attach(String tab, IList<pb.Image> pasted) async {
    final composer = composers(ctx)[tab];
    if (composer == null) {
      return;
    }
    try {
      final saved = await desk(ctx).claude.saveDraft(
        pb.SaveDraftRequest(
          tabId: tab,
          draft: pb.Draft(
            text: composer.field.text,
            images: composer.images.addAll(pasted),
          ),
        ),
      );
      final kept = saved.draft.images.skip(composer.images.length).toIList();
      await change(tab, (c) => c.withImages(kept));
      final now = composers(ctx)[tab];
      if (now != null) {
        unawaited(
          draftTyped(ctx, pb.SaveDraftRequest(tabId: tab, draft: now.draft)),
        );
      }
    } on Object catch (error) {
      unawaited(
        faulted(
          ctx,
          Fault(what: "attach the image", failure: Failure.of(error)),
        ),
      );
    }
  }

  Future<List<String>> send(String tab, IList<String> paths) async {
    final there = <String>[];
    for (final path in paths) {
      final file = File(path);
      try {
        if (FileSystemEntity.isDirectorySync(path)) {
          throw const Failure.said("it is a folder. Drop its files.");
        }
        var told = -1.0;
        final saved = await desk(ctx).claude.saveFile(
          file.pieces(
            sent: (part) {
              if (part - told >= 0.01) {
                told = part;
                unawaited(
                  sendingChanged(ctx, (tab, (name: file.name, part: part))),
                );
              }
            },
          ),
          options: Desk.unhurried,
        );
        there.add(saved.path);
      } on Object catch (error) {
        unawaited(
          faulted(
            ctx,
            Fault(what: "send ${file.name}", failure: Failure.of(error)),
          ),
        );
      } finally {
        await sendingChanged(ctx, (tab, null));
      }
    }
    return there;
  }

  ctx
    ..on(submitted, (submit) async* {
      final (tab, steer) = submit;
      final composer = composers(ctx)[tab];
      final state = transcripts(ctx)[tab]?.known;
      if (composer == null) {
        return;
      }
      final text = composer.field.text;
      final editing = composer.editing;
      if (editing != null) {
        unawaited(
          text.trim().isEmpty
              ? queuedDropped(
                  ctx,
                  pb.DropQueuedRequest(tabId: tab, queuedId: editing),
                )
              : queuedEdited(
                  ctx,
                  pb.EditQueuedRequest(
                    tabId: tab,
                    queuedId: editing,
                    text: text,
                  ),
                ),
        );
        await change(tab, (c) => c.cleared);
        unawaited(
          draftTyped(ctx, pb.SaveDraftRequest(tabId: tab, draft: pb.Draft())),
        );
        return;
      }
      // Sent to a machine that is away it would be gone: it stays typed.
      if (link(ctx) case Down()) {
        unawaited(
          faulted(
            ctx,
            Fault(
              what: "send the message",
              failure: Failure.said(
                "${remoteMachine(ctx) ?? "deskd"} is offline. It stays in the "
                "input box; send it again later.",
              ),
            ),
          ),
        );
        return;
      }
      if (text.trim().isEmpty && composer.images.isEmpty) {
        final queue = state?.queue ?? const <pb.QueuedMessage>[];
        if (steer && queue.isNotEmpty) {
          unawaited(queuedSteered(ctx, (tab, queue.first)));
        }
        return;
      }
      final during = switch (state?.turn) {
        pb.TurnState.TURN_STATE_WORKING ||
        pb.TurnState.TURN_STATE_WAITING_FOR_YOU ||
        pb.TurnState.TURN_STATE_STARTING => true,
        _ => false,
      };
      unawaited(
        messageSent(
          ctx,
          pb.SendRequest(
            tabId: tab,
            text: text,
            images: composer.images,
            priority: during && !steer
                ? pb.Priority.PRIORITY_NEXT
                : pb.Priority.PRIORITY_NOW,
          ),
        ),
      );
      await change(tab, (c) => c.cleared);
      unawaited(
        draftTyped(ctx, pb.SaveDraftRequest(tabId: tab, draft: pb.Draft())),
      );
    }, concurrency: Concurrency.queue)
    ..on(pasted, (paste) async* {
      final (tab, inline) = paste;
      final field = composers(ctx)[tab]?.field;
      if (field == null) {
        return;
      }
      if (!inline) {
        final files = await Pasteboard.files();
        if (files.isNotEmpty) {
          await dropped(ctx, (tab, files.toIList()));
          return;
        }
        final image = await Pasteboard.image;
        if (image != null) {
          await attach(
            tab,
            IList([pb.Image(mediaType: "image/png", data: image)]),
          );
          return;
        }
      }
      final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text ?? "";
      if (text.isEmpty) {
        return;
      }
      if (!inline && utf8.encode(text).length >= 32 * 1024) {
        try {
          final saved = await desk(ctx).claude
              .savePaste(pb.SavePasteRequest(text: text));
          field.insert(saved.path);
        } on Object catch (_) {
          field.insert(text);
        }
        return;
      }
      field.insert(text);
    }, concurrency: Concurrency.queue)
    ..on(dropped, (drop) async* {
      final (tab, paths) = drop;
      final images = await Future.wait(
        paths
            .where((path) => path.mediaType != null)
            .map(
              (path) async => pb.Image(
                mediaType: path.mediaType,
                data: await File(path).readAsBytes(),
              ),
            ),
      );
      if (images.isNotEmpty) {
        await attach(tab, images.toIList());
      }
      final others = paths.where((path) => path.mediaType == null);
      if (others.isEmpty) {
        return;
      }
      // A path on this Mac means nothing to a session elsewhere: the file goes
      // to its machine, and its path there is what the message names.
      final there = remoteMachine(ctx) == null
          ? others
          : await send(tab, others.toIList());
      if (there.isNotEmpty) {
        composers(ctx)[tab]?.field.insert(there.join(" "));
      }
    }, concurrency: Concurrency.queue)
    ..on(recalled, (recall) async* {
      final (tab, step) = recall;
      if (composers(ctx)[tab]?.prompts == null) {
        await promptsWanted(ctx, tab);
      }
      final composer = composers(ctx)[tab];
      final prompts = composer?.prompts ?? const IListConst<String>([]);
      if (composer == null || prompts.isEmpty) {
        return;
      }
      final at = (composer.recalled ?? -1) + step;
      if (at < 0) {
        await change(tab, (c) => c.cleared);
        unawaited(
          draftTyped(ctx, pb.SaveDraftRequest(tabId: tab, draft: pb.Draft())),
        );
        return;
      }
      final index = at.clamp(0, prompts.length - 1);
      composer.field.value = TextEditingValue(
        text: prompts[index],
        selection: TextSelection.collapsed(offset: prompts[index].length),
      );
      await change(tab, (c) => c.copyWith(recalled: index));
    }, concurrency: Concurrency.queue)
    ..on(queuedPicked, (pick) async* {
      final (tab, message) = pick;
      final composer = composers(ctx)[tab];
      if (composer == null) {
        return;
      }
      composer.field.value = TextEditingValue(
        text: message.text,
        selection: TextSelection.collapsed(offset: message.text.length),
      );
      composer.focus.requestFocus();
      await change(tab, (c) => c.copyWith(editing: message.id));
    });
  return true;
}, debugLabel: "composing");
