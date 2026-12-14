import "package:desk/app/scroll/smooth_scroll.dart";
import "package:flutter/rendering.dart";
import "package:material_ui/material_ui.dart";

class Grows extends SingleChildRenderObjectWidget {
  const Grows({required this.controller, super.child, super.key});

  final SmoothScrollController controller;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderGrows(controller);

  @override
  void updateRenderObject(BuildContext context, RenderGrows renderObject) =>
      renderObject.controller = controller;
}

class RenderGrows extends RenderProxyBox {
  RenderGrows(this.controller);

  SmoothScrollController controller;
  double? _height;

  double? get _offset {
    RenderObject? node = this;
    for (var depth = 0; depth < 5 && node != null; depth++) {
      if (node.parentData case final SliverMultiBoxAdaptorParentData data) {
        return data.layoutOffset;
      }
      node = node.parent;
    }
    return null;
  }

  @override
  void performLayout() {
    super.performLayout();
    final before = _height;
    final now = size.height;
    _height = now;
    if (before != null && before != now) {
      controller.smooth?.grew(now - before, _offset);
    }
  }
}

class AboveProbe extends LeafRenderObjectWidget {
  const AboveProbe({required this.controller, super.key});

  final SmoothScrollController controller;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderAboveProbe(controller);

  @override
  void updateRenderObject(
    BuildContext context,
    RenderAboveProbe renderObject,
  ) => renderObject.controller = controller;
}

class RenderAboveProbe extends RenderSliver {
  RenderAboveProbe(this.controller);

  SmoothScrollController controller;

  @override
  void performLayout() {
    controller.smooth?.above = constraints.precedingScrollExtent;
    geometry = SliverGeometry.zero;
  }
}
