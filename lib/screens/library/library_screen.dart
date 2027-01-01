import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/models/collection_types.dart';
import 'package:fladder/models/view_model.dart';
import 'package:fladder/providers/views_provider.dart';
import 'package:fladder/providers/lite_browse_preferences.dart';
import 'package:fladder/screens/library/lite_browse_controls.dart';
import 'package:fladder/providers/connectivity_provider.dart';
import 'package:fladder/routes/auto_router.gr.dart';
import 'package:fladder/screens/home_screen.dart';
import 'package:fladder/screens/metadata/refresh_metadata.dart';
import 'package:fladder/screens/shared/nested_scaffold.dart';
import 'package:fladder/screens/syncing/offline_library.dart';
import 'package:fladder/theme.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/fladder_image.dart';
import 'package:fladder/util/focus_provider.dart';
import 'package:fladder/util/localization_helper.dart';
import 'package:fladder/util/sliver_list_padding.dart';
import 'package:fladder/widgets/shared/horizontal_list.dart';
import 'package:fladder/widgets/shared/ensure_visible.dart';
import 'package:fladder/widgets/shared/item_actions.dart';
import 'package:fladder/widgets/shared/pull_to_refresh.dart';

@RoutePage()
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  bool refreshing = false;

  Future<void> refresh() async {
    if (refreshing || ref.read(offlineStateProvider)) return;
    setState(() => refreshing = true);
    try {
      await ref.read(viewsProvider.notifier).fetchViews();
    } finally {
      if (mounted) setState(() => refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final library = ref.watch(viewsProvider);
    final views = library.views;
    final offline = ref.watch(offlineStateProvider);
    ref.listen(offlineStateProvider, (previous, next) {
      if (previous == true && !next) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) refresh();
        });
      }
    });
    if (offline) return const OfflineLibrary();
    final padding = AdaptiveLayout.adaptivePadding(context);
    final layout = ref.watch(liteLayoutProvider('collections'));

    return NestedScaffold(
      body: PullToRefresh(
        refreshOnStart: true,
        contextRefresh: false,
        onRefresh: refresh,
        child: (context) => CustomScrollView(
          controller: AdaptiveLayout.scrollOf(context, HomeTabs.library),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const DefaultSliverTopBadding(),
            SliverPadding(
              padding: padding.copyWith(top: 12, bottom: 12),
              sliver: SliverToBoxAdapter(
                child: LiteBrowseHeader(
                  title: context.localized.library(views.length),
                  actions: [
                    const LiteLayoutButton(scope: 'collections'),
                    IconButton(
                      tooltip: context.localized.search,
                      onPressed: () => context.pushRoute(LibrarySearchRoute()),
                      icon: const Icon(IconsaxPlusLinear.search_normal_1),
                    ),
                    IconButton(
                      tooltip: context.localized.forceRefresh,
                      onPressed: refreshing ? null : refresh,
                      icon: const Icon(IconsaxPlusLinear.refresh),
                    ),
                    IconButton(
                      tooltip: context.localized.settings,
                      onPressed: () => context.pushRoute(const SettingsRoute()),
                      icon: const Icon(IconsaxPlusLinear.setting_3),
                    ),
                  ],
                ),
              ),
            ),
            if (views.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: refreshing || library.loading
                      ? const CircularProgressIndicator()
                      : Text(context.localized.noResults),
                ),
              )
            else
              SliverPadding(
                padding: padding,
                sliver: SliverToBoxAdapter(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      const gap = 12.0;
                      final columns = layout.columns(constraints.maxWidth, tileWidth: 200);
                      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
                      return Wrap(
                        spacing: gap,
                        runSpacing: gap,
                        children: [
                          for (final (index, view) in views.indexed)
                            SizedBox(
                              key: ValueKey(view.id),
                              width: width,
                              child: Builder(
                                builder: (tileContext) => FocusButton(
                                  autoFocus: index == 0 && AdaptiveLayout.inputDeviceOf(context) == InputDevice.dPad,
                                  onFocusChanged: (focused) {
                                    if (focused) tileContext.ensureVisible(alignment: 0.5);
                                  },
                                  onTap: () => view.navigateToView(context),
                                  child: layout == LiteLayout.list
                                      ? Row(
                                          children: [
                                            SizedBox(
                                              width: 112, height: 63,
                                              child: FladderImage(
                                                image: view.imageData?.primary,
                                                fit: BoxFit.cover,
                                                placeHolder: Center(child: Icon(view.collectionType.icon)),
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(child: Text(view.name, maxLines: 2, overflow: TextOverflow.ellipsis)),
                                          ],
                                        )
                                      : Column(
                                          crossAxisAlignment: CrossAxisAlignment.stretch,
                                          children: [
                                            AspectRatio(
                                              aspectRatio: 16 / 9,
                                              child: FladderImage(
                                                image: view.imageData?.primary,
                                                fit: BoxFit.cover,
                                                placeHolder: Center(child: Icon(view.collectionType.icon, size: 42)),
                                              ),
                                            ),
                                            Padding(
                                              padding: const EdgeInsets.all(8),
                                              child: Text(
                                                view.name,
                                                style: Theme.of(context).textTheme.titleMedium,
                                                maxLines: 2,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              ),
            const DefaultSliverBottomPadding(),
          ],
        ),
      ),
    );
  }
}

class LibraryRow extends ConsumerWidget {
  const LibraryRow({
    super.key,
    required this.views,
    this.selectedView,
    required this.padding,
    this.onSelected,
    this.onLongPress,
    this.viewActions,
    this.enableImageCache = true,
  });

  final List<ViewModel> views;
  final ViewModel? selectedView;
  final EdgeInsets padding;
  final FutureOr Function(ViewModel selected)? onSelected;
  final FutureOr Function(ViewModel selected)? onLongPress;
  final List<ItemActionButton> Function(ViewModel item)? viewActions;
  final bool enableImageCache;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HorizontalList(
      label: context.localized.library(views.length),
      items: views,
      height: 155,
      autoFocus: true,
      startIndex: selectedView != null ? views.indexOf(selectedView!) : null,
      contentPadding: padding,
      itemBuilder: (context, index) {
        final view = views[index];
        final isSelected = selectedView == view;
        final List<ItemActionButton> combinedViewActions = [
          ItemActionButton(
            label: Text(context.localized.search),
            icon: const Icon(IconsaxPlusLinear.search_normal),
            action: () => context.pushRoute(LibrarySearchRoute(parentId: [view.id])),
          ),
          ItemActionButton(
            label: Text(context.localized.scanLibrary),
            icon: const Icon(IconsaxPlusLinear.refresh),
            action: () => showRefreshPopup(context, view.id, view.name),
          ),
          ...?viewActions?.call(view),
        ];
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            FocusButton(
              key: Key(view.id),
              onTap: isSelected ? null : () => onSelected?.call(view),
              onLongPress: onLongPress != null
                  ? () => onLongPress?.call(view)
                  : () => context.pushRoute(LibrarySearchRoute(parentId: [view.id])),
              onSecondaryTapDown: (details) async {
                Offset localPosition = details.globalPosition;
                RelativeRect position = RelativeRect.fromLTRB(
                  localPosition.dx,
                  localPosition.dy,
                  localPosition.dx,
                  localPosition.dy,
                );
                await showMenu(
                  context: context,
                  position: position,
                  items: combinedViewActions.popupMenuItems(useIcons: true),
                );
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: FladderTheme.smallShape.borderRadius,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: isSelected ? 1.0 : 0.0),
                    width: isSelected ? 3 : 0,
                  ),
                ),
                clipBehavior: Clip.hardEdge,
                width: 200,
                child: ClipRRect(
                  borderRadius: FladderTheme.smallShape.borderRadius,
                  child: AspectRatio(
                    aspectRatio: 1.60,
                    child: FladderImage(
                      image: view.imageData?.primary,
                      fit: BoxFit.cover,
                      cachedImage: enableImageCache,
                      placeHolder: Center(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          spacing: 8,
                          children: [
                            Icon(view.collectionType.icon),
                            Text(
                              view.name,
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              spacing: 8,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (isSelected)
                  Container(
                    height: 12,
                    width: 12,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Theme.of(context).colorScheme.primary),
                  ),
                Text(
                  view.name,
                  style: Theme.of(context).textTheme.titleMedium,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.start,
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}
