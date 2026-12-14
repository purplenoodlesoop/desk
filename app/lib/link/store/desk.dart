import "dart:io";

import "package:caffeine/caffeine.dart";
import "package:desk/gen/desk/v1/claude.pbgrpc.dart";
import "package:desk/gen/desk/v1/events.pbgrpc.dart";
import "package:desk/gen/desk/v1/shell.pbgrpc.dart";
import "package:desk/gen/desk/v1/status.pbgrpc.dart";
import "package:desk/gen/desk/v1/tabs.pbgrpc.dart";
import "package:desk/gen/desk/v1/workspace.pbgrpc.dart";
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
    ClientChannel(
      InternetAddress(Desk.socketPath, type: InternetAddressType.unix),
      port: 0,
      options: const ChannelOptions(
        credentials: ChannelCredentials.insecure(),
        connectTimeout: Duration(seconds: 3),
      ),
    ),
  );

  static final _unary = CallOptions(timeout: const Duration(seconds: 15));

  static String get socketPath {
    final home = Platform.environment["DESK_HOME"];
    final base = home == null || home.isEmpty
        ? "${Platform.environment["HOME"]}/Library/Application Support/desk"
        : home;
    return "$base/deskd.sock";
  }

  final ClientChannel channel;
  final WorkspaceClient workspace;
  final TabsClient tabs;
  final ClaudeClient claude;
  final ShellClient shell;
  final StatusClient status;
  final EventsClient events;
}

final desk = Store<Desk>.accum((ctx) {
  final client = Desk.local();
  ctx.on(ctx.dispose, (_) async* {
    await client.channel.shutdown();
  });
  return client;
}, debugLabel: "desk");
