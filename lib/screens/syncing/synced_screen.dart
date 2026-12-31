import 'package:material_ui/material_ui.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/providers/connectivity_provider.dart';
import 'package:fladder/providers/sync_provider.dart';
import 'package:fladder/screens/home_screen.dart';
import 'package:fladder/screens/shared/nested_scaffold.dart';
import 'package:fladder/screens/syncing/sync_list_item.dart';
import 'package:fladder/screens/syncing/offline_library.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/focus_provider.dart';
import 'package:fladder/util/localization_helper.dart';
import 'package:fladder/util/sliver_list_padding.dart';
import 'package:fladder/widgets/navigation_scaffold/components/background_image.dart';
import 'package:fladder/widgets/shared/pull_to_refresh.dart';

@RoutePage()
class SyncedScreen extends ConsumerStatefulWidget {
  const SyncedScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SyncedScreenState();
}

class _SyncedScreenState extends ConsumerState<SyncedScreen> {
  @override
  Widget build(BuildContext context) {
    if (ref.watch(offlineStateProvider)) return const OfflineLibrary(tab: HomeTabs.sync);
    final items = ref.watch(syncProvider.select((value) => value.items));
    final padding = AdaptiveLayout.adaptivePadding(context);

    return PullToRefresh(
      refreshOnStart: true,
      onRefresh: () => ref.read(syncProvider.notifier).refresh(),
      child: (context) => NestedScaffold(
        background: BackgroundImage(images: items.map((value) => value.images).nonNulls.toList()),
        body: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          controller: AdaptiveLayout.scrollOf(context, HomeTabs.sync),
          slivers: [
            const DefaultSliverTopBadding(),
            if (items.isNotEmpty) ...[
              SliverToBoxAdapter(
                child: Padding(
                  padding: padding,
                  child: Text(
                    context.localized.downloadsTitle,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ),
              SliverPadding(
                padding: padding,
                sliver: SliverList.builder(
                  itemBuilder: (context, index) {
                    final item = items[index];
                    return FocusProvider(
                      autoFocus: index == 0,
                      child: SyncListItem(syncedItem: item),
                    );
                  },
                  itemCount: items.length,
                ),
              ),
            ] else ...[
              SliverFillRemaining(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      context.localized.noItemsSynced,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(width: 16),
                    const Icon(
                      IconsaxPlusLinear.cloud_cross,
                    )
                  ],
                ),
              )
            ],
            const DefaultSliverBottomPadding(),
          ],
        ),
      ),
    );
  }
}
