import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/models/library_search/library_search_options.dart';
import 'package:fladder/models/view_model.dart';
import 'package:fladder/providers/library_search_provider.dart';
import 'package:fladder/screens/library_search/widgets/library_views.dart';
import 'package:fladder/screens/shared/nested_scaffold.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/localization_helper.dart';
import 'package:fladder/util/sliver_list_padding.dart';

/// Opening a library is not a search. This screen has just the selected
/// library's name, a back/refresh action, and its media grid.
class LibraryBrowseScreen extends ConsumerStatefulWidget {
  const LibraryBrowseScreen({required this.view, super.key});

  final ViewModel view;

  @override
  ConsumerState<LibraryBrowseScreen> createState() => _LibraryBrowseScreenState();
}

class _LibraryBrowseScreenState extends ConsumerState<LibraryBrowseScreen> {
  final scrollController = ScrollController();

  Key get providerKey => ValueKey('direct-browse:${widget.view.id}');
  bool initialLoadComplete = false;

  @override
  void initState() {
    super.initState();
    scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    await ref.read(librarySearchProvider(providerKey).notifier).initBrowse(widget.view);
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
    return NestedScaffold(
      body: RefreshIndicator(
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
                child: Row(
                  children: [
                    BackButton(onPressed: () => context.router.maybePop()),
                    Expanded(
                      child: Text(
                        widget.view.name.isEmpty ? context.localized.library(1) : widget.view.name,
                        style: Theme.of(context).textTheme.headlineSmall,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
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
                          : Text(context.localized.noItemsToShow),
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
    );
  }
}
