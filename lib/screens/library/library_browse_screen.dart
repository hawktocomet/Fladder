import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/models/library_search/library_search_options.dart';
import 'package:fladder/models/view_model.dart';
import 'package:fladder/providers/library_search_provider.dart';
import 'package:fladder/providers/lite_browse_preferences.dart';
import 'package:fladder/screens/library/lite_browse_controls.dart';
import 'package:fladder/screens/library_search/widgets/library_views.dart';
import 'package:fladder/screens/shared/nested_scaffold.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/localization_helper.dart';
import 'package:fladder/util/refresh_state.dart';
import 'package:fladder/util/sliver_list_padding.dart';

/// Opening a library is not a search. This screen has just the selected
/// library's name, a back/refresh action, and its media grid.
class LibraryBrowseScreen extends ConsumerStatefulWidget {
  const LibraryBrowseScreen({required this.view, super.key}) : favoriteRevision = null;
  const LibraryBrowseScreen.favorites({required this.favoriteRevision, super.key}) : view = null;

  final ViewModel? view;
  final int? favoriteRevision;
  bool get favorites => view == null;

  @override
  ConsumerState<LibraryBrowseScreen> createState() => _LibraryBrowseScreenState();
}

class _LibraryBrowseScreenState extends ConsumerState<LibraryBrowseScreen> {
  final scrollController = ScrollController();

  final refreshKey = GlobalKey<RefreshIndicatorState>();
  String get scope => widget.favorites ? 'favorites' : 'library:${widget.view!.id}';
  Key get providerKey => ValueKey('direct-browse:$scope:${widget.favoriteRevision ?? 0}:${widget.key}');
  bool initialLoadComplete = false;

  @override
  void initState() {
    super.initState();
    scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final notifier = ref.read(librarySearchProvider(providerKey).notifier);
    final sort = ref.read(liteSortProvider(scope));
    if (widget.favorites) {
      await notifier.initFavoriteBrowse(sort: sort);
    } else {
      await notifier.initBrowse(widget.view!, sort: sort);
    }
    if (mounted) setState(() => initialLoadComplete = true);
  }

  void _onScroll() {
    if (!mounted || !scrollController.hasClients) return;
    if (scrollController.position.extentAfter < 600) {
      ref.read(librarySearchProvider(providerKey).notifier).loadMore();
    }
  }

  @override
  void dispose() {
    scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(librarySearchProvider(providerKey));
    final failed = ref.read(librarySearchProvider(providerKey).notifier).browseFailed;
    final padding = AdaptiveLayout.adaptivePadding(context);
    final layout = ref.watch(liteLayoutProvider(scope));
    return NestedScaffold(
      body: RefreshState(
        refreshKey: refreshKey,
        child: RefreshIndicator(
        key: refreshKey,
        onRefresh: _refresh,
        child: CustomScrollView(
          controller: scrollController,
          scrollCacheExtent: ScrollCacheExtent.pixels(MediaQuery.sizeOf(context).height * 2),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            const DefaultSliverTopBadding(),
            SliverPadding(
              padding: padding.copyWith(top: 12, bottom: 12),
              sliver: SliverToBoxAdapter(
                child: LiteBrowseHeader(
                  title: widget.favorites
                      ? context.localized.favorites
                      : widget.view!.name.isEmpty ? context.localized.library(1) : widget.view!.name,
                  leading: widget.favorites ? null : BackButton(onPressed: () => context.router.maybePop()),
                  actions: [
                    LiteSortButton(
                      scope: scope,
                      enabled: !state.loading,
                      onChanged: (_) {
                        _refresh();
                        if (scrollController.hasClients) scrollController.jumpTo(0);
                      },
                    ),
                    LiteLayoutButton(scope: scope),
                    IconButton(
                      tooltip: context.localized.forceRefresh,
                      onPressed: state.loading ? null : _refresh,
                      icon: const Icon(IconsaxPlusLinear.refresh),
                    ),
                  ],
                ),
              ),
            ),
            if (state.posters.isNotEmpty)
              SliverPadding(
                padding: padding,
                sliver: LibraryViews(
                  key: providerKey,
                  items: state.posters,
                  groupByType: GroupBy.none,
                  liteLayout: layout,
                ),
              )
            else
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: state.loading || !initialLoadComplete
                      ? const CircularProgressIndicator()
                      : failed
                          ? FilledButton.icon(
                              onPressed: _refresh,
                              icon: const Icon(IconsaxPlusLinear.refresh),
                              label: Text(context.localized.forceRefresh),
                            )
                          : Text(widget.favorites ? 'Favorite a movie or show to see it here.' : context.localized.noItemsToShow),
                ),
              ),
            if (state.posters.isNotEmpty && state.loading)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.all(12),
                  child: Center(child: CircularProgressIndicator()),
                ),
              ),
            if (state.posters.isNotEmpty && failed)
              SliverToBoxAdapter(
                child: Center(
                  child: FilledButton.icon(
                    onPressed: _refresh,
                    icon: const Icon(IconsaxPlusLinear.refresh),
                    label: Text(context.localized.forceRefresh),
                  ),
                ),
              ),
            const DefaultSliverBottomPadding(),
          ],
        ),
      ),
      ),
    );
  }
}
