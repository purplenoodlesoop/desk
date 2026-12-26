import "dart:async";
import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/composer.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/actions.dart";
import "package:desk/claude/store/composers.dart";
import "package:desk/claude/store/composing.dart";
import "package:desk/gen/desk/v1/claude.pbgrpc.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/store/remote.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:fixnum/fixnum.dart";
import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:grpc/grpc.dart";

class _Claude extends ClaudeServiceBase {
  final files = <String, List<int>>{};

  @override
  Future<SaveFileResponse> saveFile(
    ServiceCall call,
    Stream<SaveFileRequest> request,
  ) async {
    var name = "";
    final bytes = <int>[];
    await for (final piece in request) {
      name = piece.name.isEmpty ? name : piece.name;
      bytes.addAll(piece.data);
    }
    files[name] = bytes;
    return SaveFileResponse(path: "/forge/files/$name");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

HistoryResponse _page(List<int> ids, {bool earlier = false}) => HistoryResponse(
  items: [for (final id in ids) Item(id: "$id", content: .userText("$id"))],
  state: ClaudeTabState(tabId: "t"),
  sequence: Int64(1),
  earlier: earlier,
);

List<String> _ids(Transcript transcript) => [
  ...?transcript.seen?.items.map((item) => item.id),
];

void main() {
  test("what was read stays readable while the machine is away and until it is "
      "loaded again, and the turns read before join the new ones", () {
    final read = const Transcript.unloaded().loading
        .withHistory(_page([3, 4], earlier: true))
        .withEarlier(_page([1, 2]));
    expect(_ids(read), ["1", "2", "3", "4"]);
    final away = read.forgotten;
    expect(_ids(away), ["1", "2", "3", "4"]);
    expect(_ids(away.refused), ["1", "2", "3", "4"]);
    expect(_ids(away.loading), ["1", "2", "3", "4"]);
    final back = away.loading.withHistory(_page([4, 5], earlier: true));
    expect(_ids(back), ["1", "2", "3", "4", "5"]);
    expect((back as Loaded).earlier, isFalse, reason: "all of it is here");
    final far = away.loading.withHistory(_page([8, 9], earlier: true));
    expect(_ids(far), ["8", "9"], reason: "a gap is never hidden");
    expect((far as Loaded).earlier, isTrue);
  });

  Future<(Scope, _Claude, Composer, List<String>)> tab(Link now) async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final claude = _Claude();
    final server = Server.create(services: [claude]);
    await server.serve(address: "127.0.0.1", port: 0);
    addTearDown(() => server.shutdown().ignore());
    final composer = Composer(
      field: TextEditingController(),
      focus: FocusNode(),
    );
    final scope = Scope(
      overrides: {
        desk.overrideWith(Desk.at("127.0.0.1", server.port ?? 0)),
        remoteMachine.overrideWith(Store.accum((_) => "forge")),
        link.overrideWith(Store.accum((_) => now)),
        composers.overrideWith(Store.accum((_) => IMap({"t": composer}))),
      },
    );
    addTearDown(scope.dispose);
    final said = <String>[];
    scope
      ..read(composing)
      ..read(
        Store<bool>.accum((ctx) {
          ctx
            ..on(messageSent).run((message) => said.add("sent ${message.text}"))
            ..on(
              faulted,
            ).run((fault) => said.add("${fault.what}: ${fault.failure.plain}"));
          return true;
        }),
      );
    return (scope, claude, composer, said);
  }

  test("a file dropped on another machine's tab goes there, whole, and the "
      "message names it by its path there", () async {
    final (scope, claude, composer, said) = await tab(const Link.up());
    final folder = await Directory.systemTemp.createTemp("desk-drop");
    addTearDown(() => folder.delete(recursive: true));
    final film = File("${folder.path}/ролик en.mp4");
    final bytes = [for (var at = 0; at < 300000; at++) at % 251];
    await film.writeAsBytes(bytes);
    await scope.fire(dropped, ("t", [film.path].lock)).settled;
    expect(claude.files["ролик en.mp4"], bytes);
    expect(composer.field.text.trim(), "/forge/files/ролик en.mp4");
    expect(said, isEmpty);

    await scope.fire(dropped, ("t", [folder.path].lock)).settled;
    expect(said.single, contains("it is a folder"));
  });

  test("a message to a machine that is away stays in the input box", () async {
    final (scope, _, composer, said) = await tab(
      Link.down(
        reason: "",
        detail: "",
        retryAt: DateTime.now(),
        since: DateTime.now(),
      ),
    );
    composer.field.text = "a long thought";
    await scope.fire(submitted, ("t", false)).settled;
    expect(composer.field.text, "a long thought");
    expect(said.single, contains("forge is offline"));
  });
}
