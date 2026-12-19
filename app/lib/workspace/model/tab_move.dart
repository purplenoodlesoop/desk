import "package:desk/gen/desk/v1/workspace.pb.dart";
import "package:desk/workspace/model/drop_spot.dart";
import "package:fast_immutable_collections/fast_immutable_collections.dart";

extension TabMove on Project {
  IList<String> get order => tabs.map((tab) => tab.id).toIList();

  IList<String> placed(String dragged, String target, Spot spot) {
    final rest = order.remove(dragged);
    final at = rest.indexOf(target) + (spot == Spot.after ? 1 : 0);
    return rest.insert(at, dragged);
  }

  IList<String> last(String dragged) => order.remove(dragged).add(dragged);
}
