import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// A project in the sidebar's tree: how many projects it lies inside.
typedef Nested = ({Project project, int depth});

extension Nesting on Iterable<Project> {
  /// The projects as their folders lie: one whose folder is inside another's
  /// comes right under it, a step in. Those side by side keep the owner's
  /// order. A project [closed] hides the ones inside it with its tabs.
  IList<Nested> nested({required bool Function(Project project) closed}) {
    final parents = {
      for (final project in this) project.id: _closestAround(project),
    };
    Iterable<Nested> under(String? parent, int depth) =>
        where((project) => parents[project.id] == parent).expand(
          (project) => [
            (project: project, depth: depth),
            if (!closed(project)) ...under(project.id, depth + 1),
          ],
        );
    return under(null, 0).toIList();
  }

  String? _closestAround(Project inner) => fold<Project?>(
    null,
    (closest, outer) =>
        inner.folder.liesIn(outer.folder) &&
            (closest == null || closest.folder.length < outer.folder.length)
        ? outer
        : closest,
  )?.id;
}

extension on String {
  bool liesIn(String outer) {
    final folder = outer.endsWith("/") ? outer : "$outer/";
    return length > folder.length && startsWith(folder);
  }
}
