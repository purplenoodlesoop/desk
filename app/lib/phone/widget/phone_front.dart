import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/machine/model/machine.dart";
import "package:desk/machine/model/remote_tab.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/phone/phone_router.gr.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// The phone in place of a window: a tab that a machine brings to the front,
/// such as a fork, opens full screen. Nothing of this is seen.
class PhoneFront extends StatefulWidget {
  const PhoneFront({super.key});

  @override
  State<PhoneFront> createState() => _PhoneFrontState();
}

class _PhoneFrontState extends State<PhoneFront> {
  late final StreamSubscription<String> _brought;

  @override
  void initState() {
    super.initState();
    _brought = Caffeine.of(context).listen(tabFocused, _show);
  }

  @override
  void dispose() {
    unawaited(_brought.cancel());
    super.dispose();
  }

  Future<void> _show(String leaf) async {
    final brought = remoteTabOf(leaf);
    if (brought == null) {
      return;
    }
    final (:machine, :tab, project: _) = brought;
    if (MachineSet.read(context)?.named(machine) case Remote(:final scope)) {
      // The answer that names a new tab can come before the news of it.
      bool listed(WorkspaceSnapshot snapshot) => snapshot.tab(tab) != null;
      final there =
          listed(scope.read(workspace)) ||
          await scope
              .stream(workspace)
              .any(listed)
              .timeout(const Duration(seconds: 10), onTimeout: () => false);
      if (there && mounted) {
        await context.router.push(PhoneTabRoute(machine: machine, tab: tab));
      }
    }
  }

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
