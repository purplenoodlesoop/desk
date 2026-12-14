extension Backoff on int {
  Duration get backoff => Duration(
    seconds: switch (this) {
      0 => 5,
      1 => 10,
      2 => 20,
      3 => 40,
      _ => 60,
    },
  );
}
