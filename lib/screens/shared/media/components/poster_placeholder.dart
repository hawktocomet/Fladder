import 'package:material_ui/material_ui.dart';

import 'package:fladder/models/item_base_model.dart';
import 'package:fladder/util/localization_helper.dart';

class PosterPlaceholder extends StatelessWidget {
  final ItemBaseModel item;
  const PosterPlaceholder({required this.item, super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onSurface;
    final label = item.label(context.localized);
    return LayoutBuilder(builder: (context, constraints) {
      // Compact posters already have a title beneath the artwork. An icon is
      // clearer than repeating a squeezed title inside a missing-image tile.
      if (constraints.maxWidth < 130 || constraints.maxHeight < 120) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Icon(item.type.icon, size: 32, color: color.withValues(alpha: 0.6)),
            ),
          ),
        );
      }
      return Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.topLeft,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Icon(item.type.icon, color: color.withValues(alpha: 0.5)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    item.title,
                    maxLines: 2,
                    textAlign: TextAlign.center,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 18),
                  ),
                ),
                if (label != null)
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: color.withValues(alpha: 0.75),
                          ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    });
  }
}
