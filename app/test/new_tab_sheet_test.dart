import "package:caffeine/caffeine.dart";
import "package:desk/claude/widget/refused.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/store/sessions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:desk/workspace/widget/new_tab_sheet.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

class _Listening extends StatelessWidget {
  const _Listening({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    context.state(closingTab);
    return child;
  }
}

class _Scoped extends StatelessWidget {
  const _Scoped({
    required this.snapshot,
    required this.opened,
    required this.child,
  });

  final WorkspaceSnapshot snapshot;
  final List<OpenRequest> opened;
  final Widget child;

  @override
  Widget build(BuildContext context) => Caffeine(
    scopeFactory: (_) => Scope(
      overrides: {
        workspace.overrideWith(Store.accum((_) => snapshot)),
        sessions.overrideWith(
          Store.accum(
            (_) => const IMapConst<String, IList<SessionSummary>>({}),
          ),
        ),
        closingTab.overrideWith(
          Store.accum((ctx) {
            ctx.on(tabOpened).run(opened.add);
            return null;
          }),
        ),
      },
    ),
    child: MaterialApp(
      home: Material(child: _Listening(child: child)),
    ),
  );
}

void main() {
  testWidgets("the new-tab sheet offers each available agent "
      "and opens it as an agent tab", (tester) async {
    final project = Project(id: "p", name: "desk", folder: "/work/desk");
    final snapshot = WorkspaceSnapshot(
      projects: [project],
      agents: [
        Agent(id: "opencode", name: "OpenCode", available: true),
        Agent(id: "omp", name: "oh-my-pi", available: false),
      ],
    );
    final opened = <OpenRequest>[];
    await tester.pumpWidget(
      _Scoped(
        snapshot: snapshot,
        opened: opened,
        child: NewTabSheet(project: project),
      ),
    );
    expect(find.textContaining("oh-my-pi"), findsNothing);
    await tester.tap(find.textContaining("OpenCode"));
    await tester.pump();
    expect(
      (opened.single.what as OpenRequestWhatNewAgent).newAgent.agentId,
      "opencode",
    );
    expect(opened.single.projectId, "p");
  });

  testWidgets("an agent that needs sign-in offers its own sign-in command "
      "in a shell tab", (tester) async {
    final project = Project(id: "p", name: "desk", folder: "/work/desk");
    final opened = <OpenRequest>[];
    await tester.pumpWidget(
      _Scoped(
        snapshot: WorkspaceSnapshot(projects: [project]),
        opened: opened,
        child: Refused(
          project: project,
          reason: "OpenCode needs you to sign in",
          signIn: true,
          agent: "OpenCode",
          signInCommand: "opencode auth login",
        ),
      ),
    );
    expect(find.textContaining("Claude subscription"), findsNothing);
    await tester.tap(find.text("Sign in"));
    await tester.pump();
    expect(
      (opened.single.what as OpenRequestWhatNewShell).newShell.command,
      "opencode auth login",
    );
  });
}
