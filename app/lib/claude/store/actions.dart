import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final messageSent = Event<SendRequest>(debugLabel: "messageSent");

/// A message that did not go through, for the owner to send again.
final messageKept = Event<SendRequest>(debugLabel: "messageKept");
final queuedEdited = Event<EditQueuedRequest>(debugLabel: "queuedEdited");
final queuedReordered = Event<ReorderQueuedRequest>(
  debugLabel: "queuedReordered",
);
final queuedDropped = Event<DropQueuedRequest>(debugLabel: "queuedDropped");
final queuedSteered = Event<(String, QueuedMessage)>(
  debugLabel: "queuedSteered",
);
final interrupted = Event<String>(debugLabel: "interrupted");

/// The owner goes back to before one of their messages. (tab, item)
final rewound = Event<(String, String)>(debugLabel: "rewound");
final answered = Event<AnswerRequest>(debugLabel: "answered");
final modeSet = Event<SetPermissionModeRequest>(debugLabel: "modeSet");
final modelSet = Event<SetModelRequest>(debugLabel: "modelSet");
final effortSet = Event<SetEffortRequest>(debugLabel: "effortSet");
final mcpReconnected = Event<ReconnectMcpRequest>(debugLabel: "mcpReconnected");
final mcpToggled = Event<ToggleMcpRequest>(debugLabel: "mcpToggled");
final draftTyped = Event<SaveDraftRequest>(debugLabel: "draftTyped");
final modelsWanted = Event<String>(debugLabel: "modelsWanted");

final claudeActions = Store<bool>.accum((ctx) {
  void send(
    String what,
    Future<Object?> Function(Desk desk) run, {
    Lane lane = Lane.orders,
    void Function()? failed,
  }) => unawaited(call(ctx, Call(what, run, lane: lane, failed: failed)));

  ctx
    ..on(messageSent, (request) async* {
      // It is answered once the session runs, which may take a while to start.
      send(
        "send the message",
        (d) => d.claude.send(request, options: Desk.patient),
        lane: Lane.messages,
        failed: () => unawaited(messageKept(ctx, request)),
      );
    })
    ..on(queuedEdited, (request) async* {
      send("edit the queued message", (d) => d.claude.editQueued(request));
    })
    ..on(queuedReordered, (request) async* {
      send("reorder the queue", (d) => d.claude.reorderQueued(request));
    })
    ..on(queuedDropped, (request) async* {
      send("remove the queued message", (d) => d.claude.dropQueued(request));
    })
    ..on(queuedSteered, (steer) async* {
      send("steer the queued message", (d) async {
        await d.claude.dropQueued(
          DropQueuedRequest(tabId: steer.$1, queuedId: steer.$2.id),
        );
        return d.claude.send(
          SendRequest(
            tabId: steer.$1,
            text: steer.$2.text,
            images: steer.$2.images,
            priority: Priority.PRIORITY_NOW,
          ),
        );
      });
    })
    ..on(interrupted, (tab) async* {
      send(
        "interrupt the turn",
        (d) => d.claude.interrupt(InterruptRequest(tabId: tab)),
      );
    })
    ..on(rewound, (where) async* {
      send(
        "go back",
        (d) =>
            d.claude.rewind(RewindRequest(tabId: where.$1, itemId: where.$2)),
      );
    })
    ..on(answered, (request) async* {
      send("answer", (d) => d.claude.answer(request));
    })
    ..on(modeSet, (request) async* {
      send(
        "switch the permission mode",
        (d) => d.claude.setPermissionMode(request),
      );
    })
    ..on(modelSet, (request) async* {
      send("switch the model", (d) async {
        final answer = await d.claude.setModel(request);
        // An id typed in by hand joins the list deskd offers every tab.
        unawaited(modelsWanted(ctx, request.tabId));
        return answer;
      });
    })
    ..on(effortSet, (request) async* {
      send("switch the effort", (d) => d.claude.setEffort(request));
    })
    ..on(mcpReconnected, (request) async* {
      send("reconnect the MCP server", (d) => d.claude.reconnectMcp(request));
    })
    ..on(mcpToggled, (request) async* {
      send("turn the MCP server on or off", (d) => d.claude.toggleMcp(request));
    })
    ..on(draftTyped, (request) async* {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      send(
        "save the draft",
        (d) => d.claude.saveDraft(request),
        lane: Lane.drafts,
      );
    }, concurrency: Concurrency.restart);
  return true;
}, debugLabel: "claudeActions");

/// Each opened tab's models, asked for once its conversation is loaded and it
/// is on screen: asking an agent starts it, which only opening its tab may do.
final models = Store<IMap<String, IList<Model>>>.accum((ctx) {
  Stream<IMap<String, IList<Model>>> want() async* {
    final loaded = transcripts(ctx);
    final wanted = {...shownTabs(ctx), ?reading(ctx)}
        .where((tab) => loaded[tab] is Loaded && !ctx.current.containsKey(tab))
        .toIList();
    if (wanted.isEmpty) {
      return;
    }
    yield wanted.fold(
      ctx.current,
      (known, tab) => known.add(tab, const IListConst([])),
    );
    for (final tab in wanted) {
      unawaited(modelsWanted(ctx, tab));
    }
  }

  ctx
    ..on(transcripts, (_) => want())
    ..on(shownTabs, (_) => want())
    ..on(reading, (_) => want())
    ..on(modelsWanted, (tab) async* {
      try {
        final answer = await desk(ctx).claude
            .listModels(ListModelsRequest(tabId: tab));
        yield ctx.current.add(tab, answer.models.toIList());
      } on Object catch (_) {
        return;
      }
    }, concurrency: Concurrency.parallel);
  return const IMapConst({});
}, debugLabel: "models");
