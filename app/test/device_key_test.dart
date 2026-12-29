import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/status.pbgrpc.dart";
import "package:desk/link/model/device_key.dart";
import "package:desk/link/model/failure.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/link/store/device_key.dart";
import "package:flutter_test/flutter_test.dart";
import "package:grpc/grpc.dart";

class _Status extends StatusServiceBase {
  final keys = <String?>[];

  @override
  Future<GetStatusResponse> getStatus(
    ServiceCall call,
    GetStatusRequest request,
  ) async {
    keys.add(call.clientMetadata?["desk-key"]);
    return GetStatusResponse();
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  test("the key for an address is the one that deskd makes too", () {
    final key = DeviceKey.parse("01" * 32);
    expect(
      key?.keyFor("192.0.2.41:7740"),
      "8e108d9d9e91792199d0de8899ea730cbf3ab7b9d7ed56c750512dbe02cc0b21",
    );
    expect(
      key?.keyFor("192.0.2.2:7740"),
      isNot(key?.keyFor("192.0.2.41:7740")),
    );
    expect(DeviceKey.parse("01" * 31), isNull);
  });

  test("the secret is made once", () async {
    final folder = Directory.systemTemp.createTempSync("desk-key");
    addTearDown(() => folder.deleteSync(recursive: true));
    Future<String?> read() async {
      final scope = Scope(
        overrides: {deviceKey.overrideWith(deviceKeyIn(() async => folder))},
      );
      addTearDown(scope.dispose);
      return (await scope.read(deviceKey))?.text;
    }

    final first = await read();
    expect(first, hasLength(64));
    expect(await read(), first);
  });

  test("every call to another machine carries its key", () async {
    final status = _Status();
    final server = Server.create(services: [status]);
    await server.serve(address: "127.0.0.1", port: 0);
    addTearDown(server.shutdown);
    final port = server.port ?? 0;
    final key = DeviceKey.random();
    final client = Desk.remote("127.0.0.1", port, key: Future.value(key));
    addTearDown(client.channel.terminate);
    await client.status.getStatus(GetStatusRequest());
    client.channel.redial();
    await client.status.getStatus(GetStatusRequest());
    final expected = key.keyFor("127.0.0.1:$port");
    expect(status.keys, [expected, expected]);
  });

  test("a device that is not let in is told so, and not to wait", () {
    const refused = Failure.grpc(GrpcError.unauthenticated("no"));
    expect(refused.reasonAfter(Duration.zero), Failure.stranger);
  });
}
