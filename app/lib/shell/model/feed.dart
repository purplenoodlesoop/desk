import "dart:typed_data";

import "package:desk/gen/desk/v1/events.pb.dart" as wire;
import "package:desk/gen/desk/v1/shell.pb.dart";

import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:flterm/flterm.dart";
import "package:freezed_annotation/freezed_annotation.dart";
import "package:material_ui/material_ui.dart";

part "feed.freezed.dart";

@freezed
sealed class Feed with _$Feed {
  const Feed._();

  const factory Feed.reading({
    required TerminalController terminal,
    required FocusNode focus,
    @Default(IListConst([])) IList<wire.Event> pending,
    ReadResponse? read,
    @Default(false) bool sized,
  }) = Reading;
  const factory Feed.live({
    required TerminalController terminal,
    required FocusNode focus,
    @Default(false) bool exited,
    @Default(0) int exitCode,
  }) = Live;

  TerminalController get controller => switch (this) {
    Reading(:final terminal) || Live(:final terminal) => terminal,
  };

  FocusNode get node => switch (this) {
    Reading(:final focus) || Live(:final focus) => focus,
  };

  factory Feed.replayed(
    TerminalController terminal,
    FocusNode focus,
    IList<wire.Event> pending,
    ReadResponse read,
  ) {
    terminal.write(Uint8List.fromList(read.data));
    for (final event in pending.where((e) => e.sequence > read.sequence)) {
      if (event.kind case wire.EventKindShellOutput(:final shellOutput)) {
        terminal.write(Uint8List.fromList(shellOutput.data));
      }
    }
    return Feed.live(
      terminal: terminal,
      focus: focus,
      exited: read.exited,
      exitCode: read.exitCode,
    );
  }

  Feed get flushed => switch (this) {
    Reading(
      :final terminal,
      :final focus,
      :final pending,
      read: final read?,
      sized: true,
    ) =>
      Feed.replayed(terminal, focus, pending, read),
    _ => this,
  };

  void dispose() {
    controller.dispose();
    node.dispose();
  }
}
