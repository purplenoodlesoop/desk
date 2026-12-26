import "dart:async";

import "package:auto_route/auto_route.dart";
import "package:desk/app/press.dart";
import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/tabs.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/phone/phone_router.gr.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/actions.dart";
import "package:desk/workspace/store/tab_actions.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart" hide Tab;

/// Adds a project on a machine from the phone: its folders are that
/// machine's, so the folder's path there is typed, as the Mac does for a
/// remote machine. [context] is inside that machine's scope.
Future<void> askForProject(BuildContext context, String machine) async {
  final scope = Caffeine.of(context);
  final folder = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Tone.sheet.color,
    builder: (sheet) => _FolderSheet(machine: machine),
  );
  if (folder != null && folder.trim().isNotEmpty) {
    await scope.fire(projectAdded, folder.trim()).settled;
  }
}

class _FolderSheet extends StatefulWidget {
  const _FolderSheet({required this.machine});

  final String machine;

  @override
  State<_FolderSheet> createState() => _FolderSheetState();
}

class _FolderSheetState extends State<_FolderSheet> {
  final _field = TextEditingController();

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  void _add() => Navigator.of(context).pop(_field.text);

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      16,
      16,
      16,
      16 + MediaQuery.viewInsetsOf(context).bottom,
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        Text(
          "Add a project on ${widget.machine}",
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Tone.bright.color,
          ),
        ),
        TextField(
          controller: _field,
          autofocus: true,
          autocorrect: false,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _add(),
          decoration: InputDecoration(
            hintText: "Folder on ${widget.machine}",
            filled: true,
            fillColor: Tone.field.color,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide.none,
            ),
          ),
        ),
        FilledButton(onPressed: _add, child: const Text("Add project")),
      ],
    ),
  );
}

/// Opens a new tab in [project] from the phone: a Claude session, one of the
/// agents the machine's deskd offers, or a shell. Once the machine lists the
/// new tab, it opens full screen. [context] is inside that machine's scope.
Future<void> askForTab(
  BuildContext context,
  String machine,
  Project project,
) async {
  final scope = Caffeine.of(context);
  final router = context.router;
  final agents = scope.read(workspace).agents.where((agent) => agent.available);
  final request = await showModalBottomSheet<OpenRequest>(
    context: context,
    backgroundColor: Tone.sheet.color,
    builder: (sheet) => _NewTabSheet(
      project: project,
      agents: [for (final agent in agents) (agent.id, agent.name)],
    ),
  );
  if (request == null) {
    return;
  }
  final before = {
    for (final tab
        in scope.read(workspace).project(project.id)?.tabs ?? <Tab>[])
      tab.id,
  };
  await scope.fire(tabOpened, request).settled;
  for (var waited = 0; waited < 50; waited++) {
    final now = scope.read(workspace).project(project.id)?.tabs ?? <Tab>[];
    final fresh = now.where((tab) => !before.contains(tab.id)).firstOrNull;
    if (fresh != null) {
      await router.push(PhoneTabRoute(machine: machine, tab: fresh.id));
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}

/// What a new tab can be: its request, opened off the Mac's screen (the
/// phone moves no window).
OpenRequest newTabRequest(String project, {bool shell = false, String? agent}) {
  final request = OpenRequest(
    projectId: project,
    placement: Placement(where: .offscreen(Offscreen())),
  );
  if (shell) {
    request.what = .newShell(NewShell());
  } else if (agent != null) {
    request.what = .newAgent(NewAgent(agentId: agent));
  } else {
    request.what = .newClaude(NewClaude());
  }
  return request;
}

class _NewTabSheet extends StatelessWidget {
  const _NewTabSheet({required this.project, required this.agents});

  final Project project;
  final List<(String, String)> agents;

  @override
  Widget build(BuildContext context) {
    void pick(OpenRequest request) => Navigator.of(context).pop(request);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(
              "New tab in ${project.name}",
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: Tone.bright.color,
              ),
            ),
            _Choice(
              label: "Claude",
              onTap: () => pick(newTabRequest(project.id)),
            ),
            for (final (id, name) in agents)
              _Choice(
                label: name,
                onTap: () => pick(newTabRequest(project.id, agent: id)),
              ),
            _Choice(
              label: "Shell",
              onTap: () => pick(newTabRequest(project.id, shell: true)),
            ),
          ],
        ),
      ),
    );
  }
}

class _Choice extends StatelessWidget {
  const _Choice({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Press(
    onTap: onTap,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: Tone.edge.color),
    ),
    child: SizedBox(
      height: 48,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            label,
            style: TextStyle(fontSize: 14, color: Tone.text.color),
          ),
        ),
      ),
    ),
  );
}
