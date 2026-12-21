import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/keyboard/model/command.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "jump.freezed.dart";

@freezed
sealed class Jump with _$Jump {
  const Jump._();

  const factory Jump.project(Project project) = ProjectJump;
  const factory Jump.tab(Tab tab, Project project) = TabJump;
  const factory Jump.session(SessionSummary session, Project project) =
      SessionJump;
  const factory Jump.command(Command command) = CommandJump;

  /// Words found in a tab's conversation.
  /// Words found in a tab's conversation; [machine] names the machine when
  /// the tab is on another machine than the active one.
  const factory Jump.hit(
    SearchHit hit,
    Tab tab,
    Project project, {
    @Default("") String machine,
  }) = HitJump;

  String get label => switch (this) {
    ProjectJump(:final project) => project.name,
    TabJump(:final tab) => tab.name,
    SessionJump(:final session) =>
      session.title.isEmpty ? session.sessionId : session.title,
    CommandJump(:final command) => command.label,
    HitJump(:final hit) => hit.snippet,
  };

  String get detail => switch (this) {
    ProjectJump() => "Project",
    TabJump(:final project) => project.name,
    SessionJump(:final project) => "Continue in ${project.name}",
    CommandJump(:final command) => command.keys,
    HitJump(:final hit, :final tab, :final machine) => [
      if (hit.owner) "You",
      tab.name,
      if (machine.isNotEmpty) machine,
    ].join(" · "),
  };
}
