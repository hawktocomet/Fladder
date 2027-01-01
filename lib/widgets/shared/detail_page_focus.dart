import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fladder/widgets/shared/ensure_visible.dart';

/// Vertical controller traversal within a media detail page. Flutter's
/// default traversal can lose a row after it scrolls out of the viewport,
/// particularly when the next row is in a different FocusTraversalGroup.
/// Keep the scope local, use actual button positions, and scroll even when
/// there is no currently laid-out target (e.g. a long synopsis).
class DetailPageFocus extends StatefulWidget {
  const DetailPageFocus({required this.controller, required this.child, this.enabled = true, super.key});

  final ScrollController controller;
  final Widget child;
  final bool enabled;

  @override
  State<DetailPageFocus> createState() => _DetailPageFocusState();
}

class _DetailPageFocusState extends State<DetailPageFocus> {
  final _scope = FocusScopeNode(debugLabel: 'Media detail');

  @override
  void initState() {
    super.initState();
    FocusManager.instance.addEarlyKeyEventHandler(_onEarlyKey);
  }

  KeyEventResult _onEarlyKey(KeyEvent event) {
    // Handle arrow keys before nested controls/scrollables can swallow them.
    // Do not intercept a dialog, another route, or a hidden detail page.
    if (!mounted || !widget.enabled || ModalRoute.of(context)?.isCurrent != true ||
        !TickerMode.of(context) || (!_scope.hasFocus && !FocusScope.of(context).hasFocus)) {
      return KeyEventResult.ignored;
    }
    return _onKey(_scope, event);
  }

  @override
  void dispose() {
    FocusManager.instance.removeEarlyKeyEventHandler(_onEarlyKey);
    _scope.dispose();
    super.dispose();
  }

  Rect? _rect(FocusNode node) {
    final render = node.context?.findRenderObject();
    if (render is! RenderBox || !render.attached || !render.hasSize) return null;
    final rect = node.rect;
    return rect.isFinite && !rect.isEmpty ? rect : null;
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!widget.enabled) return KeyEventResult.ignored;
    final down = event.logicalKey == LogicalKeyboardKey.arrowDown;
    if (!down && event.logicalKey != LogicalKeyboardKey.arrowUp) return KeyEventResult.ignored;
    if (event is KeyUpEvent) return KeyEventResult.handled;
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) return KeyEventResult.ignored;

    final current = FocusManager.instance.primaryFocus;
    final currentRect = current == null || current is FocusScopeNode || !_scope.hasFocus ? null : _rect(current);
    {
      final candidates = <(FocusNode, Rect)>[];
      for (final candidate in _scope.traversalDescendants) {
        if (candidate == current || candidate is FocusScopeNode || !candidate.canRequestFocus || candidate.skipTraversal) {
          continue;
        }
        final rect = _rect(candidate);
        if (rect == null) continue;
        if (currentRect == null) {
          candidates.add((candidate, rect));
          continue;
        }
        final delta = (rect.center.dy - currentRect.center.dy) * (down ? 1 : -1);
        // Different-height controls in a single action row are not a new row.
        final verticalOverlap = math.min(rect.bottom, currentRect.bottom) - math.max(rect.top, currentRect.top);
        if (delta > 2 && verticalOverlap < math.min(rect.height, currentRect.height) * 0.45) {
          candidates.add((candidate, rect));
        }
      }
      if (candidates.isNotEmpty) {
        // The scope itself can own focus while details are still loading.
        // Recover to the first actual control instead of scrolling forever.
        if (currentRect == null) {
          candidates.sort((a, b) {
            final vertical = (down ? 1 : -1) * a.$2.top.compareTo(b.$2.top);
            return vertical != 0 ? vertical : a.$2.left.compareTo(b.$2.left);
          });
          final target = candidates.first.$1;
          target.requestFocus();
          final targetContext = target.context;
          if (targetContext != null) revealFocusedItem(targetContext);
          return KeyEventResult.handled;
        }
        final closestRow = candidates.map((entry) => (entry.$2.center.dy - currentRect.center.dy).abs())
            .reduce((a, b) => a < b ? a : b);
        final row = candidates.where((entry) => (entry.$2.center.dy - currentRect.center.dy).abs() <= closestRow + 12).toList();
        row.sort((a, b) => (a.$2.center.dx - currentRect.center.dx).abs()
            .compareTo((b.$2.center.dx - currentRect.center.dx).abs()));
        final target = row.first.$1;
        target.requestFocus();
        final targetContext = target.context;
        if (targetContext != null) revealFocusedItem(targetContext);
        return KeyEventResult.handled;
      }
    }

    // A synopsis can exceed the viewport, or the next sliver may not be
    // built yet. Never let an up/down press escape into a hidden rail.
    if (widget.controller.hasClients) {
      final position = widget.controller.position;
      if (position.hasContentDimensions) {
        final offset = (position.pixels + position.viewportDimension * (down ? 0.55 : -0.55))
            .clamp(position.minScrollExtent, position.maxScrollExtent).toDouble();
        if ((offset - position.pixels).abs() > 1) {
          position.animateTo(offset, duration: const Duration(milliseconds: 200), curve: Curves.easeOutCubic);
        }
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) => FocusScope(
    node: _scope,
    autofocus: true,
    child: widget.child,
  );
}
