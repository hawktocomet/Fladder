import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/providers/connectivity_provider.dart';
import 'package:fladder/providers/offline_library_provider.dart';
import 'package:fladder/providers/lite_browse_preferences.dart';
import 'package:fladder/screens/library/lite_browse_controls.dart';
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
    final layout = ref.watch(liteLayoutProvider('offline'));
    final sort = ref.watch(liteSortProvider('offline'));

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
              child: LiteBrowseHeader(
                title: '${context.localized.offline} ${context.localized.library(1)}',
                actions: [
                  const LiteSortButton(scope: 'offline'),
                  const LiteLayoutButton(scope: 'offline'),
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
            data: (items) {
              if (items.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(child: Text(context.localized.noItemsSynced)),
                );
              }
              // Never mutate the provider's database-backed result.
              final sorted = [...items]..sort((a, b) => sort.compare(a.itemModel!, b.itemModel!));
              return SliverPadding(
                padding: padding,
                sliver: SliverLayoutBuilder(builder: (context, constraints) {
                  final columns = layout.columns(constraints.crossAxisExtent);
                  return GridFocusTraveler(
                    crossAxisCount: columns,
                    itemCount: sorted.length,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: 0.65,
                      mainAxisExtent: layout == LiteLayout.list ? 96 : null,
                    ),
                    itemBuilder: (context, selectedIndex, index) {
                      final synced = sorted[index];
                      final item = synced.itemModel!;
                      final data = synced.userData ?? item.userData;
                      final art = FladderImage(
                        image: synced.images?.primary ?? item.getPosters?.primary,
                        fit: BoxFit.cover,
                        placeHolder: const Center(child: Icon(IconsaxPlusLinear.video_play, size: 40)),
                      );
                      final label = Text(
                        item.detailedName(context.localized) ?? item.name,
                        maxLines: 2, overflow: TextOverflow.ellipsis,
                      );
                      final progress = data.progress > 0 && data.progress < 100
                          ? LinearProgressIndicator(value: (data.progress / 100).clamp(0.0, 1.0).toDouble())
                          : const SizedBox.shrink();
                      return FocusButton(
                        key: ValueKey(synced.id),
                        onTap: () => item.navigateTo(context, ref: ref),
                        onLongPress: () => showSyncItemDetails(context, synced, ref),
                        onFocusChanged: (focused) {
                          if (focused) context.ensureVisible(alignment: 0.5);
                        },
                        child: layout == LiteLayout.list
                          ? Row(children: [
                              SizedBox(width: 60, height: 90, child: art),
                              const SizedBox(width: 10),
                              Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [label, progress])),
                              Icon(data.played ? Icons.check_circle_outline : Icons.download_done),
                            ])
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: Stack(fit: StackFit.expand, children: [
                                  art,
                                  Positioned(top: 6, right: 6,
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(6)),
                                      child: Padding(padding: const EdgeInsets.all(4),
                                        child: Icon(data.played ? Icons.check_circle_outline : Icons.download_done,
                                          size: 18, color: Colors.white)))),
                                ])),
                                progress,
                                Padding(padding: const EdgeInsets.all(6), child: label),
                              ]),
                      );
                    },
                  );
                }),
              );
            },
          ),
          const DefaultSliverBottomPadding(),
        ],
      ),
    );
  }
}
