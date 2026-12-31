import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/providers/connectivity_provider.dart';
import 'package:fladder/providers/offline_library_provider.dart';
import 'package:fladder/screens/home_screen.dart';
import 'package:fladder/screens/shared/nested_scaffold.dart';
import 'package:fladder/screens/syncing/sync_item_details.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/fladder_image.dart';
import 'package:fladder/util/focus_provider.dart';
import 'package:fladder/util/localization_helper.dart';
import 'package:fladder/util/sliver_list_padding.dart';
import 'package:fladder/widgets/shared/ensure_visible.dart';
import 'package:fladder/widgets/shared/grid_focus_traveler.dart';

/// Display actual downloaded media instead of the server library when offline.
/// The download-management page remains available when connected.
class OfflineLibrary extends ConsumerWidget {
  const OfflineLibrary({super.key, this.tab = HomeTabs.library});

  final HomeTabs tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final downloads = ref.watch(offlineLibraryProvider);
    final padding = AdaptiveLayout.adaptivePadding(context);
    final columns = ((MediaQuery.sizeOf(context).width - padding.horizontal) / 150).floor().clamp(2, 7).toInt();

    void reconnect() {
      ref.invalidate(offlineLibraryProvider);
      ref.read(connectivityStatusProvider.notifier).checkConnectivity(immediate: true);
    }

    return NestedScaffold(
      body: CustomScrollView(
        controller: AdaptiveLayout.scrollOf(context, tab),
        slivers: [
          const DefaultSliverTopBadding(),
          SliverPadding(
            padding: padding.copyWith(top: 12, bottom: 12),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${context.localized.offline} ${context.localized.library(1)}',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: context.localized.forceRefresh,
                    onPressed: reconnect,
                    icon: const Icon(IconsaxPlusLinear.refresh),
                  ),
                ],
              ),
            ),
          ),
          downloads.when(
            loading: () => const SliverFillRemaining(
              hasScrollBody: false,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: FilledButton(
                  onPressed: reconnect,
                  child: Text(context.localized.forceRefresh),
                ),
              ),
            ),
            data: (items) => items.isEmpty
                ? SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: Text(context.localized.noItemsSynced)),
                  )
                : SliverPadding(
                    padding: padding,
                    sliver: GridFocusTraveler(
                      crossAxisCount: columns,
                      itemCount: items.length,
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 0.65,
                      ),
                      itemBuilder: (context, selectedIndex, index) {
                        final synced = items[index];
                        final item = synced.itemModel!;
                        return FocusButton(
                          key: ValueKey(synced.id),
                          onTap: () => item.navigateTo(context, ref: ref),
                          onLongPress: () => showSyncItemDetails(context, synced, ref),
                          onFocusChanged: (focused) {
                            if (focused) context.ensureVisible(alignment: 0.5);
                          },
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                child: FladderImage(
                                  image: synced.images?.primary ?? item.getPosters?.primary,
                                  fit: BoxFit.cover,
                                  placeHolder: const Center(child: Icon(IconsaxPlusLinear.video_play, size: 40)),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(6),
                                child: Text(
                                  item.detailedName(context.localized) ?? item.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
          ),
          const DefaultSliverBottomPadding(),
        ],
      ),
    );
  }
}
