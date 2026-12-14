import "package:caffeine/caffeine.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final picked = Event<(String, String, String, bool)>(debugLabel: "picked");
final otherOpened = Event<String>(debugLabel: "otherOpened");

final picks = Store<IMap<String, IMap<String, ISet<String>>>>.accum((ctx) {
  ctx.on(picked, (pick) async* {
    final (request, question, label, multi) = pick;
    final answers = ctx.current[request] ?? const IMapConst({});
    final chosen = answers[question] ?? const ISetConst({});
    final next = multi
        ? (chosen.contains(label) ? chosen.remove(label) : chosen.add(label))
        : ISet([label]);
    yield ctx.current.add(request, answers.add(question, next));
  });
  return const IMapConst({});
}, debugLabel: "picks");

final othersOpen = Store<ISet<String>>.accum((ctx) {
  ctx.on(otherOpened, (request) async* {
    yield ctx.current.add(request);
  });
  return const ISetConst({});
}, debugLabel: "othersOpen");
