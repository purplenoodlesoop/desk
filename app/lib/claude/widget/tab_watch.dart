import "package:caffeine/caffeine.dart";
import "package:desk/app/watch.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

abstract class TabWatch<R> extends Watch<IMap<String, Transcript>, R> {
  const TabWatch({required this.tab, super.key});

  final String tab;

  @override
  Store<IMap<String, Transcript>> get store => transcripts;
}

abstract class SteadyWatch extends TabWatch<ClaudeTabState?> {
  const SteadyWatch({required super.tab, super.key});

  @override
  ClaudeTabState? pick(IMap<String, Transcript> value) => value[tab]?.known;

  @override
  bool same(ClaudeTabState? before, ClaudeTabState? after) =>
      identical(before, after) ||
      (before != null && after != null && before.steady == after.steady);
}

extension Steady on ClaudeTabState {
  ClaudeTabState get steady =>
      hasLiveness() ? (deepCopy()..clearLiveness()) : this;
}
