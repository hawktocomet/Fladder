import 'package:material_ui/material_ui.dart';

import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fladder/providers/settings/client_settings_provider.dart';
import 'package:fladder/widgets/navigation_scaffold/components/destination_model.dart';
import 'package:fladder/widgets/shared/custom_tooltip.dart';

class SideNavigationButtons extends ConsumerWidget {
  const SideNavigationButtons({
    super.key,
    required this.largeBar,
    required this.destinations,
    required this.tooltipPosition,
    required this.currentIndex,
    required this.shouldExpand,
    this.useOverflow = true,
  });

  final bool largeBar;
  final List<DestinationModel> destinations;
  final TooltipPosition tooltipPosition;
  final int currentIndex;
  final bool shouldExpand;
  final bool useOverflow;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expandedSideBar = ref.watch(clientSettingsProvider.select((value) => value.expandSideBar));
    return Column(
      mainAxisAlignment: !largeBar ? MainAxisAlignment.center : MainAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: destinations
          .mapIndexed(
            (index, destination) => CustomTooltip(
              tooltipContent: expandedSideBar
                  ? null
                  : Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Text(destination.label, style: Theme.of(context).textTheme.titleSmall),
                      ),
                    ),
              position: tooltipPosition,
              child: destination.toNavigationButton(
                currentIndex == index,
                true,
                shouldExpand,
                navFocusNode: index == 0 && useOverflow,
              ),
            ),
          )
          .toList(),
    );
  }
}

class LabelDivider extends StatelessWidget {
  final String label;
  final Widget? action;
  final bool shouldExpand;

  const LabelDivider({required this.label, this.action, required this.shouldExpand, super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (shouldExpand)
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.75)),
              ),
            ),
          ),
        const SizedBox(width: 8),
        Expanded(
          child: Divider(indent: shouldExpand ? 0 : 16, endIndent: action != null ? 0 : 16),
        ),
        if (action != null && shouldExpand) action!,
      ],
    );
  }
}
