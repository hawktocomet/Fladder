import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';

extension EnsureVisibleHelper on BuildContext {
  Future<void> ensureVisible({
    Duration duration = const Duration(milliseconds: 275),
    double alignment = 0.5,
    Curve curve = Curves.fastOutSlowIn,
    bool onlyNearest = false,
  }) {
    if (AdaptiveLayout.maybeOf(this)?.data.inputDevice == InputDevice.dPad) {
      return revealFocusedItem(this, onlyNearest: onlyNearest);
    }
    final scrollable = Scrollable.maybeOf(this);
    if (scrollable == null) return Future.value();

    final renderObject = findRenderObject();
    if (onlyNearest && renderObject != null) {
      final viewport = RenderAbstractViewport.of(renderObject);
      final target = alignment;
      final offset = viewport.getOffsetToReveal(renderObject, target).offset;
      return scrollable.position.animateTo(
        offset.clamp(
          scrollable.position.minScrollExtent,
          scrollable.position.maxScrollExtent,
        ),
        duration: duration,
        curve: curve,
      );
    }
    return Scrollable.ensureVisible(
      this,
      duration: duration,
      alignment: alignment,
      curve: curve,
    );
  }
}

/// Move only as far as necessary to reveal a controller selection. Keeping the
/// selected item in view (rather than centering every item) avoids the grid
/// jumping beneath the cursor on each directional press.
Future<void> revealFocusedItem(BuildContext context, {bool onlyNearest = false}) async {
  if (!context.mounted) return;
  final target = context.findRenderObject();
  if (target == null || !target.attached) return;
  var currentContext = context;
  var currentRender = target;
  final animations = <Future<void>>[];
  while (true) {
    final scrollable = Scrollable.maybeOf(currentContext);
    if (scrollable == null) break;
    final viewport = RenderAbstractViewport.maybeOf(currentRender);
    final position = scrollable.position;
    if (viewport != null && position.hasContentDimensions) {
      final leading = viewport.getOffsetToReveal(target, 0).offset;
      final trailing = viewport.getOffsetToReveal(target, 1).offset;
      final offset = nearestRevealOffset(position.pixels, leading, trailing)
          .clamp(position.minScrollExtent, position.maxScrollExtent)
          .toDouble();
      if ((offset - position.pixels).abs() > 1) {
        animations.add(position.animateTo(
          offset,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
        ));
      }
    }
    if (onlyNearest) break;
    currentContext = scrollable.context;
    final nextRender = currentContext.findRenderObject();
    if (nextRender == null || !nextRender.attached) break;
    currentRender = nextRender;
  }
  await Future.wait(animations);
}

/// For a target larger than its viewport, don't chase both edges.
double nearestRevealOffset(double current, double leading, double trailing) {
  final min = leading < trailing ? leading : trailing;
  final max = leading > trailing ? leading : trailing;
  return current.clamp(min, max).toDouble();
}
