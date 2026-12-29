import "dart:convert";
import "dart:math";

import "package:crypto/crypto.dart";

/// The secret of this device. Each deskd gets a key of its own, made of the
/// secret and that deskd's address, and knows of it only the fingerprint
/// (deskd/Host/Devices.kelp).
final class DeviceKey {
  const DeviceKey._(this._secret);

  factory DeviceKey.random() {
    final random = Random.secure();
    return DeviceKey._([for (var i = 0; i < _length; i++) random.nextInt(256)]);
  }

  static const _length = 32;

  final List<int> _secret;

  /// The secret from the text it is kept as, or null when that holds none.
  static DeviceKey? parse(String text) {
    final digits = text.trim();
    if (!RegExp("^[0-9a-fA-F]{${_length * 2}}\$").hasMatch(digits)) {
      return null;
    }
    return DeviceKey._([
      for (var at = 0; at < digits.length; at += 2)
        int.parse(digits.substring(at, at + 2), radix: 16),
    ]);
  }

  String get text => Digest(_secret).toString();

  Digest _keyFor(String address) =>
      Hmac(sha256, _secret).convert(utf8.encode("desk device key 1\n$address"));

  /// What is sent to the deskd at [address], `host:port` as in the list.
  String keyFor(String address) => _keyFor(address).toString();

  /// What that deskd has to know to let this device in.
  String fingerprintFor(String address) =>
      sha256.convert(_keyFor(address).bytes).toString();
}
