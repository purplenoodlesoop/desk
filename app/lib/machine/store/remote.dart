import "package:caffeine/caffeine.dart";

/// Whether this scope is a machine other than this Mac: its folders are not
/// this Mac's, so a folder is typed rather than picked.
final remoteMachine = Store<String?>.accum(
  (_) => null,
  debugLabel: "remoteMachine",
);

/// A folder on another machine is wanted; the sheet asks for its path.
final folderAsked = Event<bool>(debugLabel: "folderAsked");

final askingFolder = Store<bool>.accum((ctx) {
  ctx.on(folderAsked, (asking) async* {
    yield asking;
  });
  return false;
}, debugLabel: "askingFolder");
