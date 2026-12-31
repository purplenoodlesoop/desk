import "dart:async";

import "package:caffeine/caffeine.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/claude/store/endings.dart";
import "package:desk/claude/store/transcripts.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:desk/link/model/call.dart";
import "package:desk/link/store/calls.dart";
import "package:desk/link/store/desk.dart";
import "package:desk/workspace/model/agents.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/store/workspace.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

final messageSent = Event<SendRequest>();

/// A message that did not go through, for the owner to send again.
final messageKept = Event<SendRequest>();
final queuedEdited = Event<EditQueuedRequest>();
final queuedReordered = Event<ReorderQueuedRequest>();
final queuedDropped = Event<DropQueuedRequest>();
final queuedSteered = Event<(String, QueuedMessage)>();
final interrupted = Event<String>();

/// The owner goes back to before one of their messages, or with none named has
/// again what they went back behind. (tab, item)
final rewound = Event<(String, String)>();
final answered = Event<AnswerRequest>();
final modeSet = Event<SetPermissionModeRequest>();
final modelSet = Event<SetModelRequest>();
final effortSet = Event<SetEffortRequest>();
final agentSet = Event<SetAgentRequest>();
final mcpReconnected = Event<ReconnectMcpRequest>();
final mcpToggled = Event<ToggleMcpRequest>();
final draftTyped = Event<SaveDraftRequest>();
final modelsWanted = Event<String>();

final claudeActions = Store<bool>.accum((ctx) {
  void send(
    String what,
    Future<Object?> Function(Desk desk) run, {
    Lane lane = Lane.orders,
    void Function()? failed,
  }) => call(ctx, Call(what, run, lane: lane, failed: failed));

  ctx
    ..on(messageSent).run(
      (request) => send(
        "send the message",
        (d) => d.claude.send(request, options: Desk.patient),
        lane: Lane.messages,
        failed: () => messageKept(ctx, request),
      ),
    )
    ..on(queuedEdited).run(
      (request) =>
          send("edit the queued message", (d) => d.claude.editQueued(request)),
    )
    ..on(queuedReordered).run(
      (request) =>
          send("reorder the queue", (d) => d.claude.reorderQueued(request)),
    )
    ..on(queuedDropped).run(
      (request) => send(
        "remove the queued message",
        (d) => d.claude.dropQueued(request),
      ),
    )
    ..on(queuedSteered).run(
      (steer) => send("steer the queued message", (d) async {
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
      }),
    )
    ..on(interrupted).run(
      (tab) => send(
        "interrupt the turn",
        (d) => d.claude.interrupt(InterruptRequest(tabId: tab)),
      ),
    )
    ..on(rewound).run(
      (where) => send(
        where.$2.isEmpty ? "bring it back" : "go back",
        (d) =>
            d.claude.rewind(RewindRequest(tabId: where.$1, itemId: where.$2)),
      ),
    )
    ..on(answered)
        .run((request) => send("answer", (d) => d.claude.answer(request)))
    ..on(modeSet).run(
      (request) => send(
        "switch the permission mode",
        (d) => d.claude.setPermissionMode(request),
      ),
    )
    ..on(modelSet).run(
      (request) => send("switch the model", (d) async {
        final answer = await d.claude.setModel(request);
        // An id typed in by hand joins the list deskd offers every tab.
        modelsWanted(ctx, request.tabId);
        return answer;
      }),
    )
    ..on(effortSet).run(
      (request) =>
          send("switch the effort", (d) => d.claude.setEffort(request)),
    )
    ..on(agentSet).run(
      (request) => send("switch the agent", (d) async {
        final answer = await d.claude.setAgent(request);
        endingTold(ctx, (request, answer.wouldEnd.toIList()));
        return answer;
      }),
    )
    ..on(mcpReconnected).run(
      (request) => send(
        "reconnect the MCP server",
        (d) => d.claude.reconnectMcp(request),
      ),
    )
    ..on(mcpToggled).run(
      (request) => send(
        "turn the MCP server on or off",
        (d) => d.claude.toggleMcp(request),
      ),
    )
    ..on(draftTyped).restart((request) async* {
      await Future<void>.delayed(const Duration(milliseconds: 600));
      // One that was typed over, or whose machine is gone, ends here.
      yield (now) => now;
      send(
        "save the draft",
        (d) => d.claude.saveDraft(request),
        lane: Lane.drafts,
      );
    });
  return true;
});

/// Each opened tab's models, asked for once its conversation is loaded and it
/// is on screen: asking an agent starts it, which only opening its tab may do.
/// Another agent in the tab has models of its own. A tab is not among them
/// until its agent has answered.
final models = Store<IMap<String, IList<Model>>>.accum((ctx) {
  final asked = <String, String>{};
  String agentOf(String tab) => workspace(ctx).tab(tab)?.agent.id ?? "";

  Stream<Edit<IMap<String, IList<Model>>>> want() async* {
    final loaded = transcripts(ctx);
    final wanted = {...shownTabs(ctx), ?reading(ctx)}
        .where((tab) => loaded[tab] is Loaded && asked[tab] != agentOf(tab))
        .toIList();
    if (wanted.isEmpty) {
      return;
    }
    yield (now) => now.removeWhere((tab, _) => wanted.contains(tab));
    for (final tab in wanted) {
      asked[tab] = agentOf(tab);
      modelsWanted(ctx, tab);
    }
  }

  ctx
    ..on(transcripts).parallel((_) => want())
    ..on(shownTabs).parallel((_) => want())
    ..on(workspace).parallel((_) => want())
    ..on(reading).parallel((_) => want())
    ..on(modelsWanted).parallel((tab) async* {
      try {
        final answer = await desk(ctx).claude
            .listModels(ListModelsRequest(tabId: tab));
        yield (now) => now.add(tab, answer.models.toIList());
      } on Object catch (_) {
        yield (now) => now.putIfAbsent(tab, () => const IListConst([]));
      }
    });
  return const IMapConst({});
});
