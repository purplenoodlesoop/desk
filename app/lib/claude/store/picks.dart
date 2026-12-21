import "package:caffeine/caffeine.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// A choice made on one question: (request, question, option, any number).
final picked = Event<(String, String, String, bool)>(debugLabel: "picked");

/// "Other" chosen on one question, or left: (request, question, any number).
final otherPicked = Event<(String, String, bool)>(debugLabel: "otherPicked");

/// Words typed as one question's own answer: (request, question, text).
final otherTyped = Event<(String, String, String)>(debugLabel: "otherTyped");

/// What is chosen on each question of each open request.
typedef Chosen = ({ISet<String> options, String? other});

const _none = (options: ISetConst<String>({}), other: null);

final picks = Store<IMap<String, IMap<String, Chosen>>>.accum((ctx) {
  Chosen of(String request, String question) =>
      ctx.current[request]?[question] ?? _none;

  IMap<String, IMap<String, Chosen>> put(
    String request,
    String question,
    Chosen choice,
  ) => ctx.current.add(
    request,
    (ctx.current[request] ?? const IMapConst({})).add(question, choice),
  );

  ctx
    ..on(picked, (pick) async* {
      final (request, question, label, any) = pick;
      final now = of(request, question);
      yield put(
        request,
        question,
        any
            ? (
                options: now.options.contains(label)
                    ? now.options.remove(label)
                    : now.options.add(label),
                other: now.other,
              )
            : (options: ISet([label]), other: null),
      );
    })
    ..on(otherPicked, (pick) async* {
      final (request, question, any) = pick;
      final now = of(request, question);
      yield put(
        request,
        question,
        now.other != null
            ? (options: now.options, other: null)
            : (options: any ? now.options : const ISetConst({}), other: ""),
      );
    })
    ..on(otherTyped, (typed) async* {
      final (request, question, text) = typed;
      final now = of(request, question);
      yield put(request, question, (options: now.options, other: text));
    });
  return const IMapConst({});
}, debugLabel: "picks");

extension ChosenAnswer on Chosen {
  /// The answer this choice gives: the options picked and the words typed.
  String get answer => [
    ...options,
    if (other case final text? when text.trim().isNotEmpty) text.trim(),
  ].join(", ");
}
