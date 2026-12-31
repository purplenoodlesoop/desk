import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart" as pb;
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/workspace/model/kind.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:material_ui/material_ui.dart";

final composerChanged = Event<(String, Composer Function(Composer))>();
final promptsWanted = Event<String>();

final composers = Store<IMap<String, Composer>>.accum((ctx) {
  Composer open(String tab) {
    final field = TextEditingController();
    final composer = Composer(field: field, focus: FocusNode());
    field.addListener(
      () => draftTyped(
        ctx,
        pb.SaveDraftRequest(
          tabId: tab,
          draft: (ctx.current[tab] ?? composer).draft,
        ),
      ),
    );
    return composer;
  }

  ISet<String> claudeTabs(WorkspaceSnapshot snapshot) => snapshot.projects
      .expand((project) => project.tabs)
      .where((tab) => tab.kind.converses)
      .map((tab) => tab.id)
      .toISet();

  ctx
    ..on(workspace).parallel((snapshot) async* {
      final wanted = claudeTabs(snapshot);
      final gone = ctx.current.removeWhere((id, _) => wanted.contains(id));
      for (final composer in gone.values) {
        composer.dispose();
      }
      final kept = ctx.current.removeWhere((id, _) => !wanted.contains(id));
      final next = wanted
          .where((id) => !kept.containsKey(id))
          .fold(kept, (all, id) => all.add(id, open(id)));
      if (gone.isNotEmpty || next.length != ctx.current.length) {
        yield (_) => next;
      }
    })
    ..on(transcripts).parallel((all) async* {
      final restoring = ctx.current.entries.where(
        (entry) => !entry.value.restored && all[entry.key]?.known != null,
      );
      if (restoring.isEmpty) {
        return;
      }
      yield (now) => restoring.fold(now, (composers, entry) {
        final draft = all[entry.key]?.known?.draft ?? pb.Draft();
        if (entry.value.field.text.isEmpty && draft.text.isNotEmpty) {
          entry.value.field.text = draft.text;
        }
        final composer = entry.value.images.isEmpty
            ? entry.value.withImages(draft.images)
            : entry.value;
        return composers.add(entry.key, composer.copyWith(restored: true));
      });
    })
    ..on(composerChanged).parallel((change) async* {
      final composer = ctx.current[change.$1];
      if (composer != null) {
        yield (now) => now.add(change.$1, change.$2(composer));
      }
    })
    ..on(messageKept).parallel((message) async* {
      final composer = ctx.current[message.tabId];
      if (composer != null) {
        final held = composer.holding(message);
        draftTyped(
          ctx,
          pb.SaveDraftRequest(tabId: message.tabId, draft: held.draft),
        );
        yield (now) => now.add(message.tabId, held);
      }
    })
    ..on(promptsWanted).drop((tab) async* {
      try {
        final answer = await desk(ctx).claude
            .prompts(pb.PromptsRequest(tabId: tab));
        final composer = ctx.current[tab];
        if (composer != null) {
          yield (now) => now.add(
            tab,
            composer.copyWith(prompts: answer.prompts.toIList()),
          );
        }
      } on Object catch (_) {
        return;
      }
    })
    ..on(ctx.dispose).run((_) {
      for (final composer in ctx.current.values) {
        composer.dispose();
      }
    });
  return claudeTabs(workspace(ctx))
      .fold(const IMapConst({}), (all, id) => all.add(id, open(id)));
});
