import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:caffeine/caffeine.dart";
import "package:desk/app/glyph.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/claude/widget/claude_card.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/link/widget/call_note.dart";
import "package:desk/machine/widget/machine_set.dart";
import "package:desk/shell/widget/shell_card.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

/// One tab of one machine, full screen: its conversation and composer, or
/// its shell. Back returns to the machines.
@RoutePage()
class PhoneTabScreen extends StatelessWidget {
  const PhoneTabScreen({required this.machine, required this.tab, super.key});

  final String machine;
  final String tab;

  @override
  Widget build(BuildContext context) {
    final found = MachineSet.of(context)?.named(machine);
    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 6, 12, 2),
            child: Row(
              spacing: 6,
              children: [
                GlyphButton(
                  glyph: Glyph.back,
                  onTap: () => unawaited(context.router.maybePop()),
                ),
                Text(machine, style: TextStyle(color: Tone.quiet.color)),
              ],
            ),
          ),
          Expanded(
            child: found == null
                ? const _Gone()
                : OnMachine(
                    machine: found,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const CallNote(),
                        Expanded(child: _Tab(tab: tab)),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Tab extends StatefulWidget {
  const _Tab({required this.tab});

  final String tab;

  @override
  State<_Tab> createState() => _TabState();
}

class _TabState extends State<_Tab> {
  Scope? _scope;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _scope = Caffeine.of(context);
        unawaited(context.fire(tabRead, widget.tab));
      }
    });
  }

  @override
  void dispose() {
    // After this frame: a store may not rebuild widgets while it is drawn.
    if (_scope case final scope?) {
      final tab = widget.tab;
      scheduleMicrotask(() {
        // A machine taken off the list goes with its tab.
        if (!scope.isDisposed) {
          unawaited(scope.fire(tabLeft, tab));
        }
      });
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tab = widget.tab;
    final snapshot = context.state(workspace);
    final project = snapshot.projectOfTab(tab);
    final entry = project?.tab(tab);
    if (project == null || entry == null) {
      return const _Gone();
    }
    return entry.kind == TabKind.TAB_KIND_SHELL
        ? ShellCard(project: project, tab: entry, bare: true)
        : ClaudeCard(project: project, tab: entry, bare: true);
  }
}

class _Gone extends StatelessWidget {
  const _Gone();

  @override
  Widget build(BuildContext context) => Center(
    child: Text(
      "This tab is not there any more.",
      style: TextStyle(color: Tone.quiet.color),
    ),
  );
}
