import "dart:async";
import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/attention/store/window_focus.dart";
import "package:desk/gen/desk/v1/events.pbgrpc.dart" as wire show Event;
import "package:desk/gen/desk/v1/events.pbgrpc.dart" hide Event;
import "package:desk/gen/desk/v1/status.pbgrpc.dart";
import "package:desk/gen/desk/v1/workspace.pbgrpc.dart";
import "package:desk/link/model/link.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/link.dart";
import "package:desk/machine/store/remote.dart";
import "package:fixnum/fixnum.dart";
import "package:flutter_test/flutter_test.dart";
import "package:grpc/grpc.dart";

class _Workspace extends WorkspaceServiceBase {
  @override
  Future<GetResponse> get(ServiceCall call, GetRequest request) async =>
      GetResponse(workspace: WorkspaceSnapshot());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Status extends StatusServiceBase {
  @override
  Future<GetStatusResponse> getStatus(
    ServiceCall call,
    GetStatusRequest request,
  ) async => GetStatusResponse(status: StatusSnapshot());

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Events extends EventsServiceBase {
  int get subscribed => _subscribed;

  /// The numbers of the events that each stream begins with.
  List<int> says = [];
  final asked = <SubscribeRequest>[];
  var _subscribed = 0;

  @override
  Stream<SubscribeResponse> subscribe(
    ServiceCall call,
    SubscribeRequest request,
  ) {
    _subscribed++;
    asked.add(request);
    // Says no more and never ends, as a quiet deskd's stream does.
    return Stream.fromIterable([
      for (final number in says)
        SubscribeResponse(
          event: wire.Event(sequence: Int64(number), kind: .notify(Notify())),
        ),
    ]).followedByForEver;
  }
}

extension on Stream<SubscribeResponse> {
  Stream<SubscribeResponse> get followedByForEver async* {
    yield* this;
    await Completer<void>().future;
  }
}

/// Carries bytes to [port] until the network "goes": then the connections it
/// has stay open and silent, as a sleeping phone's do, while new ones work.
class _Network {
  _Network(this._server, int port) {
    _server.listen((near) async {
      final far = await Socket.connect(InternetAddress.loopbackIPv4, port);
      addTearDown(() {
        go();
        far.destroy();
        near.destroy();
      });
      final age = _gone;
      bool alive() => age == _gone;
      near.listen((bytes) => alive() ? far.add(bytes) : null, onError: (_) {});
      far.listen((bytes) => alive() ? near.add(bytes) : null, onError: (_) {});
    });
  }

  final ServerSocket _server;
  var _gone = 0;

  int get port => _server.port;

  void go() => _gone++;
}

final _focus = Event<bool>(debugLabel: "focus");

Future<void> _until(bool Function() done) async {
  final deadline = DateTime.now().add(const Duration(seconds: 8));
  while (!done()) {
    if (DateTime.now().isAfter(deadline)) {
      fail("still waiting after 8 s");
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

void main() {
  late _Events events;
  late _Network network;

  Future<Scope> linkedScope({required Duration beat}) async {
    events = _Events();
    final server = Server.create(services: [_Workspace(), _Status(), events]);
    await server.serve(address: InternetAddress.loopbackIPv4, port: 0);
    // Not waited for: grpc's server can wait for ever on a connection cut
    // under it a moment before.
    addTearDown(() => server.shutdown().ignore());
    network = _Network(
      await ServerSocket.bind(InternetAddress.loopbackIPv4, 0),
      server.port ?? 0,
    );
    final scope = Scope(
      overrides: {
        desk.overrideWith(Desk.at("127.0.0.1", network.port)),
        remoteMachine.overrideWith(Store.accum((_) => "forge")),
        windowFocused.overrideWith(
          Store.accum((ctx) {
            ctx.on(_focus).set((focused) => focused);
            return false;
          }),
        ),
        heartbeat.overrideWith(Store.accum((_) => beat)),
        patience.overrideWith(
          Store.accum((_) => const Duration(milliseconds: 300)),
        ),
      },
    );
    addTearDown(scope.dispose);
    scope.read(link);
    await _until(() => scope.read(link) is Up && events.subscribed == 1);
    return scope;
  }

  test("a connection that dies unheard is noticed at the next beat and "
      "dialled afresh", () async {
    final scope = await linkedScope(beat: const Duration(milliseconds: 200));
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(events.subscribed, 1, reason: "a live link is left alone");
    network.go();
    await _until(() => events.subscribed == 2 && scope.read(link) is Up);
    await Future<void>.delayed(const Duration(seconds: 1));
    expect(events.subscribed, 2, reason: "dialled once");
  });

  test("coming back to the front checks the link at once", () async {
    final scope = await linkedScope(beat: const Duration(hours: 1));
    network.go();
    await scope.fire(_focus, true).settled;
    await _until(() => events.subscribed == 2 && scope.read(link) is Up);
  });

  test(
    "what was told only once while the link was down is asked for",
    () async {
      final scope = await linkedScope(beat: const Duration(hours: 1));
      expect(
        events.asked.single.seenSequence,
        Int64.ZERO,
        reason: "a new start",
      );
      events.says = [7];
      network.go();
      await scope.fire(_focus, true).settled;
      await _until(() => events.subscribed == 2 && scope.read(link) is Up);
      await Future<void>.delayed(const Duration(milliseconds: 200));
      network.go();
      await scope.fire(_focus, false).settled;
      await scope.fire(_focus, true).settled;
      await _until(() => events.subscribed == 3);
      expect(events.asked.last.seenSequence, Int64(7));
    },
  );
}
