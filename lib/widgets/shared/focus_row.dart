import 'package:material_ui/material_ui.dart';

import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/widgets/shared/ensure_visible.dart';
import 'package:fladder/widgets/shared/horizontal_list.dart';

class FocusRow extends StatefulWidget {
  final Widget child;
  final double ensureVisibleAlignment;
  final FocusNode? focusNode;
  final WidgetOrderTraversalPolicy? traversalPolicy;
  final bool escapeToNavBar;
  final void Function(FocusNode groupNode)? onGroupFocused;
  final void Function(bool hasFocus)? onFocusChange;

  const FocusRow({
    required this.child,
    this.ensureVisibleAlignment = 0.5,
    this.focusNode,
    this.traversalPolicy,
    this.onGroupFocused,
    this.onFocusChange,
    this.escapeToNavBar = true,
    super.key,
  });

  @override
  State<FocusRow> createState() => _FocusRowState();
}

class _FocusRowState extends State<FocusRow> {
  late FocusNode _groupNode;
  FocusNode? _lastChild;

  bool get _ownsNode => widget.focusNode == null;

  late final VoidCallback _focusManagerListener;

  @override
  void initState() {
    super.initState();
    _groupNode = widget.focusNode ?? FocusNode();

    _focusManagerListener = _handleFocusManagerChange;
    FocusManager.instance.addListener(_focusManagerListener);
  }

  @override
  void dispose() {
    FocusManager.instance.removeListener(_focusManagerListener);
    if (_ownsNode) _groupNode.dispose();
    super.dispose();
  }

  void _handleFocusManagerChange() {
    final f = FocusManager.instance.primaryFocus;
    if (f != null && f != _groupNode && _groupNode.descendants.contains(f)) {
      _lastChild = f;
    }
  }

  void _focusFirstChild() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_groupNode.hasFocus) return;
      // A directional traversal may have already selected the intended child.
      // Only redirect when focus lands on the group itself.
      if (!_groupNode.hasPrimaryFocus) return;
      final nodes = _childNodes(_groupNode);
      if (nodes.isEmpty) return;

      if (widget.onGroupFocused != null) {
        widget.onGroupFocused!(_groupNode);
        return;
      }

      FocusNode target;

      if (_lastChild != null &&
          _lastChild!.canRequestFocus &&
          _lastChild!.context?.mounted == true) {
        target = _lastChild!;
      } else {
        target = nodes.first;
        _lastChild = target;
      }

      target.requestFocus();
      try {
        target.context?.ensureVisible(alignment: widget.ensureVisibleAlignment);
      } catch (_) {}

    });
  }

  @override
  Widget build(BuildContext context) {
    return FocusTraversalGroup(
      policy: widget.traversalPolicy ??
          WidgetOrderTraversalPolicy(requestFocusCallback: railAwareRequestFocus),
      child: Focus(
        focusNode: _groupNode,
        // The group is not a selectable action; its actual buttons are.
        skipTraversal: true,
        onFocusChange: (value) {
          widget.onFocusChange?.call(value);
          if (value && AdaptiveLayout.inputDeviceOf(context) == InputDevice.dPad) {
            _focusFirstChild();
          }
        },
        child: widget.child,
      ),
    );
  }
}

List<FocusNode> _childNodes(FocusNode node) =>
    node.descendants.where((n) => n.canRequestFocus && !n.skipTraversal && n.context?.mounted == true).toList()
      ..sort((a, b) => a.rect.left.compareTo(b.rect.left));
