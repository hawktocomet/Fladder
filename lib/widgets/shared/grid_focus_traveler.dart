import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/focus_provider.dart';
import 'package:fladder/widgets/navigation_scaffold/components/navigation_body.dart';
import 'package:fladder/widgets/navigation_scaffold/components/side_navigation_bar.dart';
import 'package:fladder/widgets/shared/horizontal_list.dart';

class GridFocusTraveler extends ConsumerStatefulWidget {
  final int currentIndex;
  final int itemCount;
  final int crossAxisCount;
  final Function(BuildContext context, int selectedIndex, int index) itemBuilder;
  final SliverGridDelegate gridDelegate;

  const GridFocusTraveler({
    this.currentIndex = 0,
    required this.itemCount,
    required this.crossAxisCount,
    required this.itemBuilder,
    required this.gridDelegate,
    super.key,
  });

  @override
  ConsumerState<GridFocusTraveler> createState() => _GridFocusTravelerState();
}

class _GridFocusTravelerState extends ConsumerState<GridFocusTraveler> {
  final gridNode = FocusNode(debugLabel: 'Library grid');
  late int selectedIndex = widget.currentIndex;
  bool _initializedFocus = false;

  @override
  void dispose() {
    gridNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_initializedFocus && AdaptiveLayout.inputDeviceOf(context) == InputDevice.dPad) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _initializedFocus || !FocusProvider.canAutoFocus(context)) return;
        final nodes = _childNodes(gridNode);
        if (nodes.isEmpty) return;
        _initializedFocus = true;
        // Only autofocus when nothing in this grid is already selected.
        if (!gridNode.hasFocus) railAwareRequestFocus(nodes.first);
      });
    }

    return Focus(
      focusNode: gridNode,
      canRequestFocus: false,
      skipTraversal: true,
      // This Focus wraps a SliverGrid, not a RenderBox. The default semantics
      // wrapper is a RenderBox and makes a populated library fail layout.
      // Each individual poster still supplies its own focus semantics.
      includeSemantics: false,
      child: FocusTraversalGroup(
        policy: GridFocusTravelerPolicy(
          gridNode: gridNode,
          navBarNode: navBarNode,
          crossAxisCount: widget.crossAxisCount,
          itemCount: widget.itemCount,
        ),
        child: SliverGrid.builder(
          gridDelegate: widget.gridDelegate,
          itemCount: widget.itemCount,
          itemBuilder: (context, index) => _GridItem(
            key: ValueKey(index),
            index: index,
            child: Focus(
              canRequestFocus: false,
              skipTraversal: true,
              onFocusChange: (focused) {
                if (focused) selectedIndex = index;
              },
              child: FocusProvider(
                child: Builder(builder: (context) => widget.itemBuilder(context, selectedIndex, index)),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GridItem extends StatelessWidget {
  final int index;
  final Widget child;
  const _GridItem({required this.index, required this.child, super.key});

  @override
  Widget build(BuildContext context) => child;
}

int? _itemIndex(FocusNode node) => node.context?.findAncestorWidgetOfExactType<_GridItem>()?.index;

List<FocusNode> _childNodes(FocusNode node) {
  return node.descendants.where((n) => n.canRequestFocus && !n.skipTraversal && n.context?.mounted == true).toList()
    ..sort((a, b) => (_itemIndex(a) ?? 0).compareTo(_itemIndex(b) ?? 0));
}

class GridFocusTravelerPolicy extends ReadingOrderTraversalPolicy {
  final FocusNode gridNode;
  final int crossAxisCount;
  final FocusNode navBarNode;
  final int itemCount;

  GridFocusTravelerPolicy({required this.gridNode, required this.crossAxisCount, required this.navBarNode, required this.itemCount})
    : super(requestFocusCallback: railAwareRequestFocus);

  @override
  bool inDirection(FocusNode currentNode, TraversalDirection direction) {
    // Do not include toolbar, sidebar or hidden-route controls in the grid.
    final nodes = _childNodes(gridNode);
    final current = _itemIndex(currentNode);
    if (current == null) return super.inDirection(currentNode, direction);

    final col = current % crossAxisCount;
    final isRtl = Directionality.of(currentNode.context!) == TextDirection.rtl;
    final logicalDirection = isRtl
        ? switch (direction) {
            TraversalDirection.left => TraversalDirection.right,
            TraversalDirection.right => TraversalDirection.left,
            _ => direction,
          }
        : direction;
    int? next;
    switch (logicalDirection) {
      case TraversalDirection.left:
        if (col > 0) next = current - 1;
        break;
      case TraversalDirection.right:
        if (col < crossAxisCount - 1 && current + 1 < itemCount) next = current + 1;
        break;
      case TraversalDirection.up:
        if (current >= crossAxisCount) next = current - crossAxisCount;
        break;
      case TraversalDirection.down:
        if (current + crossAxisCount < itemCount) {
          next = current + crossAxisCount;
        } else if ((current ~/ crossAxisCount) < ((itemCount - 1) ~/ crossAxisCount)) {
          // A short final row is still reachable from the rightmost column.
          next = itemCount - 1;
        }
        break;
    }

    if (next != null) {
      for (final target in nodes) {
        if (_itemIndex(target) == next) {
          railAwareRequestFocus(target);
          return true;
        }
      }
      // The neighboring lazy item might not have been laid out yet.
      // Fall back to directional traversal rather than choosing the wrong index.
      return super.inDirection(currentNode, direction);
    }

    final towardSidebar = isRtl ? TraversalDirection.right : TraversalDirection.left;
    if (direction == towardSidebar &&
        col == 0 &&
        navBarNode.canRequestFocus &&
        navBarNode.context?.mounted == true &&
        FocusProvider.canAutoFocus(navBarNode.context!)) {
      lastMainFocus = currentNode;
      navBarNode.requestFocus();
      return true;
    }
    return super.inDirection(currentNode, direction);
  }
}
