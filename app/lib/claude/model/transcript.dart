import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/gen/desk/v1/events.pb.dart" as wire;
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:freezed_annotation/freezed_annotation.dart";

part "transcript.freezed.dart";

@freezed
sealed class Transcript with _$Transcript {
  const Transcript._();

  const factory Transcript.unloaded({
    ClaudeTabState? state,

    /// The last try to load it failed.
    @Default(false) bool failed,
  }) = Unloaded;
  const factory Transcript.loading({
    ClaudeTabState? state,
    @Default(IListConst([])) IList<wire.Event> pending,
  }) = Loading;
  const factory Transcript.loaded({
    required ClaudeTabState state,
    required IList<Item> items,
    required int sequence,

    /// The conversation goes on before these items, still to be loaded.
    @Default(false) bool earlier,
  }) = Loaded;

  ClaudeTabState? get known => switch (this) {
    Unloaded(:final state) || Loading(:final state) => state,
    Loaded(:final state) => state,
  };

  Transcript get loading => switch (this) {
    Unloaded(:final state) ||
    Loading(:final state) => Transcript.loading(state: state),
    Loaded(:final state) => Transcript.loading(state: state),
  };

  Transcript get forgotten => Transcript.unloaded(state: known);

  Transcript get refused => Transcript.unloaded(state: known, failed: true);

  /// With the turns before the first one here.
  Transcript withEarlier(HistoryResponse page) => switch (this) {
    final Loaded loaded => loaded.preceded(page),
    Unloaded() || Loading() => this,
  };

  /// With one item whole that a brief history trimmed.
  Transcript withWhole(Item item) => switch (this) {
    final Loaded loaded when loaded.items.any((here) => here.id == item.id) =>
      loaded.copyWith(items: loaded.items.upserted(item)),
    Loaded() || Unloaded() || Loading() => this,
  };

  Transcript withHistory(HistoryResponse history) => switch (this) {
    Loading(:final pending) => pending.fold(
      Transcript.loaded(
        state: history.state,
        items: history.items.toIList(),
        sequence: history.sequence.toInt(),
        earlier: history.earlier,
      ),
      (transcript, event) => transcript.applied(event),
    ),
    Unloaded() || Loaded() => this,
  };

  Transcript applied(wire.Event event) => switch (this) {
    Unloaded(:final failed) =>
      event.hasClaudeState()
          ? Transcript.unloaded(state: event.claudeState, failed: failed)
          : this,
    Loading(:final pending) => Transcript.loading(
      state: event.hasClaudeState() ? event.claudeState : known,
      pending: pending.add(event),
    ),
    Loaded(:final sequence) when event.sequence.toInt() <= sequence => this,
    final Loaded loaded => loaded.folded(event),
  };
}

extension on Loaded {
  Loaded preceded(HistoryResponse page) {
    final here = {for (final item in items) item.id};
    return copyWith(
      items: page.items
          .where((item) => !here.contains(item.id))
          .toIList()
          .addAll(items),
      earlier: page.earlier,
    );
  }

  /// Whether [item] belongs to the turns still to be loaded, which bring it
  /// as it is by then.
  bool precedes(Item item) {
    final first = items.firstOrNull;
    return earlier &&
        first != null &&
        item.hasAt() &&
        first.hasAt() &&
        item.at.toDateTime().isBefore(first.at.toDateTime()) &&
        !items.any((here) => here.id == item.id);
  }

  Transcript folded(wire.Event event) => switch (event.whichKind()) {
    wire.Event_Kind.claudeState => copyWith(
      state: event.claudeState,
      sequence: event.sequence.toInt(),
    ),
    wire.Event_Kind.item => copyWith(
      items: precedes(event.item.item)
          ? items
          : items.upserted(event.item.item),
      sequence: event.sequence.toInt(),
    ),
    wire.Event_Kind.textDelta => copyWith(
      items: items.extended(event.textDelta.itemId, event.textDelta.text),
      sequence: event.sequence.toInt(),
    ),
    wire.Event_Kind.historyReset => Transcript.unloaded(state: state),
    wire.Event_Kind.workspace ||
    wire.Event_Kind.shellOutput ||
    wire.Event_Kind.shellExited ||
    wire.Event_Kind.status ||
    wire.Event_Kind.notify ||
    wire.Event_Kind.resync ||
    wire.Event_Kind.notSet => this,
  };
}

extension Items on IList<Item> {
  IList<Item> upserted(Item item) {
    final at = indexWhere((existing) => existing.id == item.id);
    return at < 0 ? add(item) : replace(at, item);
  }

  IList<Item> extended(String id, String text) {
    final at = indexWhere((existing) => existing.id == id);
    if (at < 0) {
      return add(Item(id: id, assistantText: text));
    }
    final item = this[at];
    return replace(
      at,
      item.hasThinking()
          ? (item.deepCopy()..thinking = item.thinking + text)
          : (item.deepCopy()..assistantText = item.assistantText + text),
    );
  }
}

extension TabEvent on wire.Event {
  String? get claudeTab => switch (whichKind()) {
    wire.Event_Kind.claudeState => claudeState.tabId,
    wire.Event_Kind.item => item.tabId,
    wire.Event_Kind.textDelta => textDelta.tabId,
    wire.Event_Kind.historyReset => historyReset.tabId,
    wire.Event_Kind.workspace ||
    wire.Event_Kind.shellOutput ||
    wire.Event_Kind.shellExited ||
    wire.Event_Kind.status ||
    wire.Event_Kind.notify ||
    wire.Event_Kind.resync ||
    wire.Event_Kind.notSet => null,
  };
}

extension Transcripts on IMap<String, Transcript> {
  IMap<String, Transcript> applied(wire.Event event) {
    final tab = event.claudeTab;
    if (tab == null) {
      return this;
    }
    return add(tab, (this[tab] ?? const Transcript.unloaded()).applied(event));
  }

  IMap<String, Transcript> loading(String tab) =>
      add(tab, (this[tab] ?? const Transcript.unloaded()).loading);

  IMap<String, Transcript> withHistory(String tab, HistoryResponse history) {
    final transcript = this[tab];
    return transcript == null
        ? this
        : add(tab, transcript.withHistory(history));
  }
}
