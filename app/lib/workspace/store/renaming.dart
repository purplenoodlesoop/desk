import "package:caffeine/caffeine.dart";
import "package:desk/workspace/store/workspace.dart";

/// Where a name is edited: the sidebar and a tab's header show the same one.
enum RenamePlace { sidebar, header }

typedef Renaming = ({String id, RenamePlace place});

final renameStarted = Event<Renaming>(debugLabel: "renameStarted");
final renameEnded = Event<void>(debugLabel: "renameEnded");

final renaming = Store<Renaming?>.accum((ctx) {
  ctx
    ..on(renameStarted, (what) async* {
      yield what;
    })
    ..on(renameEnded, (_) async* {
      yield null;
    })
    ..on(workspace, (snapshot) async* {
      final id = ctx.current?.id;
      final there = snapshot.projects.any(
        (project) =>
            project.id == id || project.tabs.any((tab) => tab.id == id),
      );
      if (id != null && !there) {
        yield null;
      }
    });
  return null;
}, debugLabel: "renaming");
