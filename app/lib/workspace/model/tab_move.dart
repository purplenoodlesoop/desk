import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/drop_spot.dart";
import "package:desk/workspace/model/shown.dart";
import "package:desk/workspace/model/tree.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

extension TabMove on Project {
  bool together(String a, String b) => groupOf(a)?.holds(b) ?? false;

  IList<String> get order => tabs.map((tab) => tab.id).toIList();

  IList<String> placed(String dragged, String target, Spot spot) {
    final group = together(dragged, target) ? null : groupOf(target);
    final members = order.where((id) => group?.holds(id) ?? id == target);
    final anchor = spot == Spot.after ? members.last : members.first;
    final rest = order.remove(dragged);
    final at = rest.indexOf(anchor) + (spot == Spot.after ? 1 : 0);
    return rest.insert(at, dragged);
  }

  IList<String> last(String dragged) => order.remove(dragged).add(dragged);
}
