import "dart:convert";

import "package:desk/app/when.dart";
import "package:desk/claude/model/transcript.dart";
import "package:desk/gen/desk/v1/claude.pb.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

/// Sessions opened before child sessions were negotiated still report these
/// four events. A completed tool records a notification, not a finished agent.
typedef AgentEvent = ({String id, String name, String action});
typedef AgentActivity = ({AgentEvent event, DateTime? at});

// Calls in a transcript are immutable. Do not decode the same notification
// on every new fragment of the assistant's response.
final _events = Expando<AgentEvent>();

extension LegacyAgent on ToolCall {
  AgentEvent? get agentEvent {
    if (name != "Tool" || isError || !inputJson.contains('"activityKind"')) {
      return null;
    }
    final cached = _events[this];
    if (cached != null) {
      return cached;
    }
    try {
      if (jsonDecode(inputJson)
          case {
            "agentThreadId": final String id,
            "agentPath": final String path,
            "activityKind": final String kind,
          }
          when id.isNotEmpty &&
              path.startsWith("/root/") &&
              !path.endsWith("/")) {
        final action = switch (kind) {
          "started" => "Started",
          "interacted" => "Contacted",
          "completed" => "Completed",
          "interrupted" => "Interrupted",
          _ => null,
        };
        if (action != null) {
          return _events[this] = (
            id: id,
            name: path.substring(6),
            action: action,
          );
        }
      }
    } on FormatException {
      return null;
    }
    return null;
  }
}

extension RecentAgents on Transcript {
  IList<AgentActivity> get recentAgents {
    final loaded = seen;
    if (loaded == null ||
        loaded.state.runs.any((run) => run.kind == RunKind.RUN_KIND_AGENT)) {
      return const IListConst([]);
    }
    final latest = <String, AgentActivity>{};
    for (final item in loaded.items.reversed) {
      if (item.parentToolUseId.isNotEmpty) {
        continue;
      }
      if (item.content is ItemContentAgentChange) {
        break;
      }
      if (item.content case ItemContentToolCall(:final toolCall)) {
        final event = toolCall.agentEvent;
        if (event != null) {
          latest.putIfAbsent(event.id, () => (event: event, at: item.at.time));
        }
      }
    }
    return latest.values.toIList();
  }
}
