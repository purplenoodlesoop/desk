import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/claude.pbgrpc.dart";
import "package:desk/gen/desk/v1/events.pbgrpc.dart";
import "package:desk/gen/desk/v1/shell.pbgrpc.dart";
import "package:desk/gen/desk/v1/status.pbgrpc.dart";
import "package:desk/gen/desk/v1/tabs.pbgrpc.dart";
import "package:desk/gen/desk/v1/workspace.pbgrpc.dart";
import "package:desk/link/model/device_key.dart";
import "package:desk/link/model/line.dart";
import "package:desk/link/store/device_key.dart";
import "package:grpc/grpc.dart";

final class Desk {
  Desk(this.channel)
    : workspace = WorkspaceClient(channel, options: _unary),
      tabs = TabsClient(channel, options: _unary),
      claude = ClaudeClient(channel, options: _unary),
      shell = ShellClient(channel, options: _unary),
      status = StatusClient(channel, options: _unary),
      events = EventsClient(channel);

  factory Desk.local() => Desk(
    Line(
      () => ClientChannel(
        InternetAddress(Desk.socketPath, type: InternetAddressType.unix),
        port: 0,
        options: _options,
      ),
    ),
  );

  factory Desk.remote(String host, int port, {Future<DeviceKey?>? key}) => Desk(
    Line(
      () => ClientChannel(host, port: port, options: _overNetwork),
      key: key?.then((own) => own?.keyFor("$host:$port")),
    ),
  );

  static const _options = ChannelOptions(
    credentials: ChannelCredentials.insecure(),
    connectTimeout: Duration(seconds: 3),
  );

  /// Another machine's answers come compressed, to a quarter of their size.
  static final _overNetwork = ChannelOptions(
    credentials: _options.credentials,
    connectTimeout: _options.connectTimeout,
    codecRegistry: CodecRegistry(codecs: const [GzipCodec(), IdentityCodec()]),
  );

  static Store<Desk> at(String host, int port) => Store<Desk>.accum((ctx) {
    final client = Desk.remote(host, port, key: deviceKey(ctx));
    ctx.on(ctx.dispose).parallel((_) async* {
      await client.channel.terminate();
    });
    return client;
  }, debugLabel: "desk at $host:$port");

  static final _unary = CallOptions(timeout: const Duration(seconds: 15));

  /// For what may take a slow connection a while: a deskd from before pages
  /// sends a whole conversation, tens of megabytes of it.
  static final patient = CallOptions(timeout: const Duration(seconds: 60));

  /// For a file sent to another machine, as long as it takes.
  static final unhurried = CallOptions(timeout: const Duration(hours: 6));

  /// desk's own directory: DESK_HOME, or Application Support.
  static String get home {
    final home = Platform.environment["DESK_HOME"];
    return home == null || home.isEmpty
        ? "${Platform.environment["HOME"]}/Library/Application Support/desk"
        : home;
  }

  static String get socketPath => "$home/deskd.sock";

  final Line channel;
  final WorkspaceClient workspace;
  final TabsClient tabs;
  final ClaudeClient claude;
  final ShellClient shell;
  final StatusClient status;
  final EventsClient events;
}

final desk = Store<Desk>.accum((ctx) {
  final client = Desk.local();
  // Cut, not shut down: that waits for the event stream, which never ends.
  ctx.on(ctx.dispose).parallel((_) async* {
    await client.channel.terminate();
  });
  return client;
});
