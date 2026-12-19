import "package:caffeine/caffeine.dart";
import "package:desk/attention/store/needing_you.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/update/model/build.dart";
import "package:desk/update/store/build.dart";
import "package:desk/workspace/store/shown_sidebar.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/floating_sidebar.dart";
import "package:desk/workspace/widget/sidebar.dart" show SidebarContent;
import "package:flutter/gestures.dart";
import "package:flutter/services.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

void main() {
  testWidgets("unpinned, the sidebar slides in at the left edge "
      "and away after the pointer leaves, "
      "but stays while its menu is open or a name in it is edited", (
    tester,
  ) async {
    final snapshot = WorkspaceSnapshot(
      projects: [Project(id: "p", name: "loop", folder: "/work/loop")],
      sidebar: Sidebar(width: 200, collapsed: true),
    );
    await tester.pumpWidget(
      Caffeine(
        scopeFactory: (_) => Scope(
          overrides: {
            link.overrideWith(Store.accum((_) => const Link.up())),
            installedBuild.overrideWith(
              Store.accum((_) => const Build(running: "1")),
            ),
            workspace.overrideWith(Store.accum((_) => snapshot)),
            shownSidebar.overrideWith(Store.accum((_) => snapshot.sidebar)),
            needingYou.overrideWith(Store.accum((_) => 0)),
          },
        ),
        child: const MaterialApp(
          home: Material(
            child: Stack(children: [Positioned.fill(child: FloatingSidebar())]),
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(600, 300));
    double left() => tester.getTopLeft(find.byType(SidebarContent)).dx;

    expect(left(), lessThan(0));
    await mouse.moveTo(const Offset(2, 300));
    await tester.pumpAndSettle();
    expect(left(), greaterThanOrEqualTo(0));

    await mouse.moveTo(const Offset(600, 300));
    await tester.pump(const Duration(milliseconds: 100));
    expect(left(), greaterThanOrEqualTo(0));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(left(), lessThan(0));

    Future<void> away() async {
      await mouse.moveTo(const Offset(600, 300));
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
    }

    await mouse.moveTo(const Offset(2, 300));
    await tester.pumpAndSettle();
    await tester.tap(find.text("loop"), buttons: kSecondaryButton);
    await tester.pumpAndSettle();
    await away();
    expect(left(), greaterThanOrEqualTo(0), reason: "its menu is open");

    await tester.tap(find.text("Rename"));
    await tester.pumpAndSettle();
    await away();
    expect(left(), greaterThanOrEqualTo(0), reason: "a name is edited");

    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(left(), lessThan(0));
  });
}
