import "package:caffeine/caffeine.dart";
import "package:desk/app/family.dart";
import "package:desk/app/tone.dart";
import "package:desk/claude/model/runs.dart";
import "package:desk/claude/store/runs.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:flutter_caffeine/flutter_caffeine.dart";
import "package:material_ui/material_ui.dart";

class RunOutput extends StatefulWidget {
  const RunOutput({required this.tab, required this.run, super.key});

  final String tab;
  final Run run;

  @override
  State<RunOutput> createState() => _RunOutputState();
}

class _RunOutputState extends State<RunOutput> {
  late final Scope _scope = Caffeine.of(context);

  ReadRunOutputRequest get _request =>
      ReadRunOutputRequest(tabId: widget.tab, runId: widget.run.id);

  void _show() => _scope.fire(
    widget.run.live ? runOutputOpened : runOutputWanted,
    _request,
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _scope.read(runOutputs);
        _show();
      }
    });
  }

  @override
  void didUpdateWidget(RunOutput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.run.live && !widget.run.live) {
      runOutputClosed(_scope, _request);
      _show();
    }
  }

  @override
  void dispose() {
    if (!_scope.isDisposed) {
      runOutputClosed(_scope, _request);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = context.state(runOutputs)[_request.key];
    final lines = (text ?? "").trimRight().split("\n");
    final shown = lines.length > 14 ? lines.sublist(lines.length - 14) : lines;
    return Padding(
      padding: const EdgeInsets.only(left: 22, top: 2, bottom: 6),
      child: Text(
        text == null
            ? "…"
            : (text.trim().isEmpty ? "No output yet" : shown.join("\n")),
        style: TextStyle(
          fontFamily: Family.mono.name,
          fontSize: 11.5,
          height: 1.5,
          color: Tone.muted.color,
        ),
      ),
    );
  }
}
