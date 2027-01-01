import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/providers/lite_browse_preferences.dart';

/// Tapping or selecting this one visible button cycles the layout directly.
class LiteLayoutButton extends ConsumerWidget {
  const LiteLayoutButton({required this.scope, this.choices = LiteLayout.values, super.key});

  final String scope;
  final List<LiteLayout> choices;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saved = ref.watch(liteLayoutProvider(scope));
    final layout = choices.contains(saved) ? saved : choices.first;
    final icon = switch (layout) {
      LiteLayout.grid => IconsaxPlusLinear.grid_2,
      LiteLayout.compact => IconsaxPlusLinear.grid_3,
      LiteLayout.list => IconsaxPlusLinear.grid_6,
    };
    return Tooltip(
      message: 'Change view',
      child: TextButton.icon(
        key: ValueKey('layout-$scope'),
        onPressed: () => ref.read(liteLayoutProvider(scope).notifier).cycle(choices: choices),
        icon: Icon(icon, size: 19),
        label: Text(layout.label),
      ),
    );
  }
}

class LiteSortButton extends ConsumerWidget {
  const LiteSortButton({required this.scope, this.enabled = true, this.onChanged, super.key});

  final String scope;
  final bool enabled;
  final ValueChanged<LiteSort>? onChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sort = ref.watch(liteSortProvider(scope));
    return Tooltip(
      message: 'Change sort order',
      child: TextButton.icon(
        key: ValueKey('sort-$scope'),
        onPressed: enabled
            ? () {
                final next = ref.read(liteSortProvider(scope).notifier).cycle();
                onChanged?.call(next);
              }
            : null,
        icon: const Icon(Icons.sort, size: 19),
        label: Text(sort.label),
      ),
    );
  }
}

/// Two lines on smaller displays so controls never squeeze the collection title
/// out of view. The same actions and order are available through touch and D-pad.
class LiteBrowseHeader extends StatelessWidget {
  const LiteBrowseHeader({required this.title, required this.actions, this.leading, super.key});

  final String title;
  final Widget? leading;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final heading = Text(
      title,
      style: Theme.of(context).textTheme.headlineSmall,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return LayoutBuilder(builder: (context, constraints) {
      if (constraints.maxWidth < 520) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [if (leading != null) leading!, Expanded(child: heading)]),
            Wrap(alignment: WrapAlignment.end, spacing: 2, children: actions),
          ],
        );
      }
      return Row(children: [if (leading != null) leading!, Expanded(child: heading), ...actions]);
    });
  }
}
