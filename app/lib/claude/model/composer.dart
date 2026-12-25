import "package:desk/gen/desk/v1/claude.pb.dart" as pb;
import "package:fast_immutable_collections/fast_immutable_collections.dart";
import "package:freezed_annotation/freezed_annotation.dart";
import "package:material_ui/material_ui.dart";

part "composer.freezed.dart";

@freezed
abstract class Composer with _$Composer {
  const Composer._();

  const factory Composer({
    required TextEditingController field,
    required FocusNode focus,
    @Default(IListConst([])) IList<pb.Image> images,
    @Default(false) bool restored,
    IList<String>? prompts,
    int? recalled,
    String? editing,
    @Default(0) int pick,
  }) = _Composer;

  pb.Draft get draft => pb.Draft(text: field.text, images: images);

  Composer withImages(Iterable<pb.Image> added) => copyWith(
    images: added.fold(
      images,
      (all, image) =>
          all.any((each) => each.key == image.key) ? all : all.add(image),
    ),
  );

  /// With a message that was not sent before what is typed since.
  Composer holding(pb.SendRequest message) {
    final text = [
      message.text,
      field.text,
    ].where((part) => part.isNotEmpty).join("\n\n");
    field.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
    return withImages(message.images);
  }

  Composer get cleared {
    field.clear();
    return copyWith(
      images: const IListConst([]),
      recalled: null,
      editing: null,
      pick: 0,
    );
  }

  IList<String> slashMatches(Iterable<String> commands) {
    final text = field.text;
    if (!text.startsWith("/") || text.contains(RegExp(r"\s"))) {
      return const IListConst([]);
    }
    final typed = text.substring(1).toLowerCase();
    return commands
        .map((command) => command.startsWith("/") ? command : "/$command")
        .where(
          (command) => command.substring(1).toLowerCase().startsWith(typed),
        )
        .where((command) => command != text)
        .take(8)
        .toIList();
  }

  void dispose() {
    field.dispose();
    focus.dispose();
  }
}
