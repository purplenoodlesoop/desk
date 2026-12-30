import "package:caffeine/caffeine.dart";
import "package:desk/app/theme.dart";
import "package:desk/gen/desk/v1/status.pb.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/link.dart";
import "package:desk/status/store/status.dart";
import "package:desk/status/widget/usage_card.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";

UsageWindow _window(String label, double used) =>
    UsageWindow(kind: label, label: label, utilization: used);

void main() {
  testWidgets(
    "a plan's card says whose it is, with one limit, with several and "
    "before any is known",
    (tester) async {
      Future<void> shows(List<UsageWindow> windows) async {
        await tester.pumpWidget(
          Caffeine(
            key: UniqueKey(),
            scopeFactory: (_) => Scope(
              overrides: {
                link.overrideWith(Store.accum((_) => const Link.up())),
                status.overrideWith(
                  Store.accum(
                    (_) => StatusSnapshot(
                      plans: [
                        PlanUsage(
                          agentId: "codex",
                          name: "Codex",
                          usage: Usage(
                            known: windows.isNotEmpty,
                            plan: "pro",
                            windows: windows,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              },
            ),
            child: MaterialApp(
              theme: Brightness.dark.desk,
              home: const Material(child: PlanCards()),
            ),
          ),
        );
      }

      await shows([_window("Weekly limit", 0.04)]);
      expect(find.text("Codex"), findsOneWidget);
      expect(find.text("4%"), findsOneWidget);
      expect(find.text("Pro"), findsOneWidget);
      await shows([_window("5h limit", 0.5), _window("Weekly limit", 0.04)]);
      expect(find.text("Codex 5h"), findsOneWidget);
      expect(find.text("Weekly"), findsOneWidget);
      await shows([]);
      expect(find.text("Codex: not known yet"), findsOneWidget);
    },
  );
}
