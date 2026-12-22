import "dart:async";

import "package:grpc/grpc.dart" show ClientCall, ConnectionState;
import "package:grpc/service_api.dart";

/// A channel that can be dialled afresh. A connection that died without a
/// word (a phone asleep, a network changed) keeps its streams open for ever,
/// and gRPC's own keepalive only asks it to finish once they end; dropping
/// the whole channel ends them now, and the next call dials a new one.
final class Line implements ClientChannel {
  Line(this._dial) : _channel = _dial();

  final ClientChannel Function() _dial;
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
  ) => _channel.createCall(method, requests, options);

  @override
  Stream<ConnectionState> get onConnectionStateChanged =>
      _channel.onConnectionStateChanged;

  @override
  Future<void> shutdown() => _channel.shutdown();

  @override
  Future<void> terminate() => _channel.terminate();
}
