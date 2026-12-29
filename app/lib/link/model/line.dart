import "dart:async";

import "package:grpc/grpc.dart" show ClientCall, ConnectionState;
import "package:grpc/service_api.dart";

/// A channel that can be dialled afresh. A connection that died without a
/// word (a phone asleep, a network changed) keeps its streams open for ever,
/// and gRPC's own keepalive only asks it to finish once they end; dropping
/// the whole channel ends them now, and the next call dials a new one.
final class Line implements ClientChannel {
  Line(this._dial, {this._key}) : _channel = _dial();

  final ClientChannel Function() _dial;

  /// The key of this device, for a deskd on another machine.
  final Future<String?>? _key;
  ClientChannel _channel;

  void redial() {
    final dead = _channel;
    _channel = _dial();
    dead.terminate().ignore();
  }

  @override
  ClientCall<Q, R> createCall<Q, R>(
    ClientMethod<Q, R> method,
    Stream<Q> requests,
    CallOptions options,
  ) => _channel.createCall(
    method,
    requests,
    _key == null
        ? options
        : options.mergedWith(CallOptions(providers: [_present])),
  );

  Future<void> _present(Map<String, String> metadata, String uri) async {
    if (await _key case final key?) {
      metadata["desk-key"] = key;
    }
  }

  @override
  Stream<ConnectionState> get onConnectionStateChanged =>
      _channel.onConnectionStateChanged;

  @override
  Future<void> shutdown() => _channel.shutdown();

  @override
  Future<void> terminate() => _channel.terminate();
}
