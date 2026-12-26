import "package:desk/app/tone.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:material_ui/material_ui.dart";

class TaskList extends StatelessWidget {
  const TaskList({required this.tasks, super.key});

  final List<TaskItem> tasks;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: Tone.box.color,
      borderRadius: BorderRadius.circular(8),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 3,
      children: [for (final task in tasks) _Task(task: task)],
    ),
  );
}

class _Task extends StatelessWidget {
  const _Task({required this.task});

  final TaskItem task;

  @override
  Widget build(BuildContext context) {
    final (mark, markColor, style) = switch (task.status) {
      TaskStatus.TASK_STATUS_COMPLETED => (
        "✓",
        Tone.quiet.color,
        TextStyle(
          color: Tone.quiet.color,
          decoration: TextDecoration.lineThrough,
          decorationColor: Tone.quiet.color,
        ),
      ),
      TaskStatus.TASK_STATUS_IN_PROGRESS => (
        "◐",
        Tone.accent.color,
        TextStyle(color: Tone.bright.color),
      ),
      TaskStatus.TASK_STATUS_UNSPECIFIED || TaskStatus.TASK_STATUS_PENDING => (
        "○",
        Tone.quiet.color,
        TextStyle(color: Tone.muted.color),
      ),
    };
    return Text.rich(
      TextSpan(
        style: const TextStyle(fontSize: 12, height: 1.6),
        children: [
          TextSpan(
            text: mark,
            style: TextStyle(color: markColor),
          ),
          const TextSpan(text: " "),
          TextSpan(text: task.content, style: style),
        ],
      ),
    );
  }
}
