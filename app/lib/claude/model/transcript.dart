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

    /// The conversation as it was when the machine was last heard: still
    /// there to read while it is away, and until it is loaded again.
    Loaded? before,
  }) = Unloaded;
  const factory Transcript.loading({
    ClaudeTabState? state,
    Loaded? before,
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

  /// The conversation to show: as it is, or as it was when last heard.
  Loaded? get seen => switch (this) {
    Unloaded(:final before) || Loading(:final before) => before,
    final Loaded loaded => loaded,
  };

  Transcript get loading => Transcript.loading(state: known, before: seen);

  Transcript get forgotten => Transcript.unloaded(state: known, before: seen);

  Transcript get refused =>
      Transcript.unloaded(state: known, failed: true, before: seen);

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
    Loading(:final pending, :final before) => pending.fold(
      Transcript.loaded(
        state: history.state,
        items: history.items.toIList(),
        sequence: history.sequence.toInt(),
        earlier: history.earlier,
      )._after(before),
      (transcript, event) => transcript.applied(event),
    ),
    Unloaded() || Loaded() => this,
  };

  Transcript applied(wire.Event event) => switch (this) {
    Unloaded(:final failed, :final before) => switch (event.kind) {
      wire.EventKindClaudeState(:final claudeState) => Transcript.unloaded(
        state: claudeState,
        failed: failed,
        before: before,
      ),
      _ => this,
    },
    Loading(:final pending, :final before) => Transcript.loading(
      state: switch (event.kind) {
        wire.EventKindClaudeState(:final claudeState) => claudeState,
        _ => known,
      },
      before: before,
      pending: pending.add(event),
    ),
    Loaded(:final sequence) when event.sequence.toInt() <= sequence => this,
    final Loaded loaded => loaded.folded(event),
  };
}

extension on Transcript {
  /// Loaded again after a break: the earlier turns read before it stay, when
  /// the new page goes on from them.
  Transcript _after(Loaded? before) {
    final now = this;
    if (now is! Loaded || before == null || now.items.isEmpty) {
      return now;
    }
    final joint = before.items.indexWhere(
      (item) => item.id == now.items.first.id,
    );
    return joint <= 0
        ? now
        : now.copyWith(
            items: before.items.sublist(0, joint).addAll(now.items),
            earlier: before.earlier,
          );
  }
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

  Transcript folded(wire.Event event) => switch (event.kind) {
    wire.EventKindClaudeState(:final claudeState) => copyWith(
      state: claudeState,
      sequence: event.sequence.toInt(),
    ),
    wire.EventKindItem(:final item) => copyWith(
      items: precedes(item.item) ? items : items.upserted(item.item),
      sequence: event.sequence.toInt(),
    ),
    wire.EventKindTextDelta(:final textDelta) => copyWith(
      items: items.extended(textDelta.itemId, textDelta.text),
      sequence: event.sequence.toInt(),
    ),
    wire.EventKindHistoryReset() => Transcript.unloaded(state: state),
    wire.EventKindWorkspace() ||
    wire.EventKindShellOutput() ||
    wire.EventKindShellExited() ||
    wire.EventKindStatus() ||
    wire.EventKindNotify() ||
    wire.EventKindResync() ||
    wire.EventKindNotSet() => this,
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
      return add(Item(id: id, content: .assistantText(text)));
    }
    final item = this[at];
    return replace(at, switch (item.content) {
      ItemContentThinking(:final thinking) =>
        (item.deepCopy()..content = .thinking(thinking + text)),
      ItemContentAssistantText(:final assistantText) =>
        (item.deepCopy()..content = .assistantText(assistantText + text)),
      ItemContentNotSet() => (item.deepCopy()..content = .assistantText(text)),
      ItemContentUserText() ||
      ItemContentToolCall() ||
      ItemContentPermission() ||
      ItemContentQuestion() ||
      ItemContentPlan() ||
      ItemContentCompaction() ||
      ItemContentNotice() ||
      ItemContentInterrupted() ||
      ItemContentClaudeNotice() ||
      ItemContentWorkedMs() ||
      ItemContentAgentChange() ||
      ItemContentForkOrigin() => item,
    });
  }
}

extension TabEvent on wire.Event {
  String? get claudeTab => switch (kind) {
    wire.EventKindClaudeState(:final claudeState) => claudeState.tabId,
    wire.EventKindItem(:final item) => item.tabId,
    wire.EventKindTextDelta(:final textDelta) => textDelta.tabId,
    wire.EventKindHistoryReset(:final historyReset) => historyReset.tabId,
    wire.EventKindWorkspace() ||
    wire.EventKindShellOutput() ||
    wire.EventKindShellExited() ||
    wire.EventKindStatus() ||
    wire.EventKindNotify() ||
    wire.EventKindResync() ||
    wire.EventKindNotSet() => null,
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
