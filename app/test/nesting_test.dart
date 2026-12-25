import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/folding.dart";
import "package:flutter_test/flutter_test.dart";

Project _in(String folder, {Folding folding = Folding.FOLDING_AUTO}) =>
    Project(id: folder, folder: folder, folding: folding);

List<String> _drawn(List<Project> projects) => [
  for (final (:project, :depth) in projects.tree)
    "${"  " * depth}${project.folder}",
];

void main() {
  test("a project whose folder is inside another's comes under it, however "
      "deep, and those side by side keep their order", () {
    expect(
      _drawn([
        _in("/p/vetka-bot"),
        _in("/p-other"),
        _in("/p"),
        _in("/p/studio/site"),
        _in("/p/studio"),
        _in("/p/befana/"),
      ]),
      [
        "/p-other",
        "/p",
        "  /p/vetka-bot",
        "  /p/studio",
        "    /p/studio/site",
        "  /p/befana/",
      ],
    );
  });

  test("only a project closed by hand hides those inside it", () {
    expect(_drawn([_in("/p"), _in("/p/a")]), ["/p", "  /p/a"]);
    expect(
      _drawn([
        _in("/p", folding: Folding.FOLDING_CLOSED),
        _in("/p/a"),
        _in("/q"),
      ]),
      ["/p", "/q"],
    );
  });

  test("every project is listed once, the same folder twice included", () {
    final projects = [_in("/p"), _in("/p/a"), _in("/")];
    expect(projects.tree.map((nested) => nested.project.id).toSet(), {
      "/p",
      "/p/a",
      "/",
    });
    expect(
      [Project(id: "1", folder: "/p"), Project(id: "2", folder: "/p")].tree,
      hasLength(2),
    );
  });
}
