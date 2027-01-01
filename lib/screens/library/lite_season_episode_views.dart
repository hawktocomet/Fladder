import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fladder/models/items/episode_model.dart';
import 'package:fladder/models/items/season_model.dart';
import 'package:fladder/providers/lite_browse_preferences.dart';
import 'package:fladder/providers/sync/sync_provider_helpers.dart';
import 'package:fladder/screens/library/lite_browse_controls.dart';
import 'package:fladder/screens/shared/media/episode_posters.dart';
import 'package:fladder/screens/shared/media/season_row.dart';
import 'package:fladder/util/fladder_image.dart';
import 'package:fladder/util/focus_provider.dart';
import 'package:fladder/util/humanize_duration.dart';
import 'package:fladder/util/item_base_model/item_base_model_extensions.dart';
import 'package:fladder/util/localization_helper.dart';
import 'package:fladder/util/refresh_state.dart';
import 'package:fladder/widgets/shared/ensure_visible.dart';
import 'package:fladder/widgets/shared/item_actions.dart';
import 'package:fladder/widgets/shared/modal_bottom_sheet.dart';

class LiteSeasons extends ConsumerWidget {
  const LiteSeasons({required this.seasons, required this.padding, super.key});
  final List<SeasonModel> seasons;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = ref.watch(liteLayoutProvider('seasons'));
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LiteBrowseHeader(title: context.localized.season(seasons.length),
            actions: const [LiteLayoutButton(scope: 'seasons')]),
          LiteDetailGrid(
              layout: layout,
              tileWidth: 145,
              aspectRatio: 0.65,
              listExtent: 94,
              itemCount: seasons.length,
              itemKey: (index) => ValueKey(seasons[index].id),
              itemBuilder: (context, index) {
                final season = seasons[index];
                if (layout != LiteLayout.list) {
                  return Focus(
                    key: ValueKey(season.id),
                    canRequestFocus: false,
                    skipTraversal: true,
                    onFocusChange: (focused) { if (focused) context.ensureVisible(); },
                    child: SeasonPoster(season: season, key: ValueKey('season-poster-${season.id}')),
                  );
                }
                return FocusButton(
                  key: ValueKey(season.id),
                  onFocusChanged: (focused) { if (focused) context.ensureVisible(); },
                  onTap: () async {
                    await season.navigateTo(context, ref: ref);
                    if (context.mounted) context.refreshData();
                  },
                  onLongPress: () => showBottomSheetPill(
                    context: context, item: season,
                    content: (ctx, controller) => ListView(
                      shrinkWrap: true, controller: controller,
                      children: season.generateActions(context, ref).listTileItems(ctx, useIcons: true),
                    ),
                  ),
                  child: Row(children: [
                    SizedBox(width: 60, height: 90,
                      child: FladderImage(image: season.images?.primary ?? season.parentImages?.primary, fit: BoxFit.cover)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(season.localizedName(context.localized), maxLines: 2, overflow: TextOverflow.ellipsis),
                        Text(context.localized.episode(season.episodes.isNotEmpty ? season.episodes.length : season.episodeCount)),
                      ])),
                    if (season.userData.played) const Icon(Icons.check_circle_outline),
                  ]),
                );
              },
          ),
        ],
      ),
    );
  }
}

class LiteEpisodes extends ConsumerWidget {
  const LiteEpisodes({required this.episodes, required this.padding, super.key});
  final List<EpisodeModel> episodes;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final layout = ref.watch(liteLayoutProvider('episodes'));
    return Padding(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          LiteBrowseHeader(title: context.localized.episode(episodes.length),
            actions: const [LiteLayoutButton(scope: 'episodes')]),
          LiteDetailGrid(
              layout: layout,
              tileWidth: 230,
              aspectRatio: 1.6,
              listExtent: 88,
              itemCount: episodes.length,
              itemKey: (index) => ValueKey(episodes[index].id),
              itemBuilder: (context, index) {
                final episode = episodes[index];
                Future<void> open() async {
                  await episode.navigateTo(context, ref: ref);
                  if (context.mounted) context.refreshData();
                }
                final actions = episode.generateActions(context, ref);
                if (layout != LiteLayout.list) {
                  return EpisodePoster(
                    key: ValueKey(episode.id), episode: episode, actions: actions, onTap: open,
                    onLongPress: () => showBottomSheetPill(
                      context: context, item: episode,
                      content: (ctx, controller) => ListView(
                        shrinkWrap: true, controller: controller,
                        children: actions.listTileItems(ctx, useIcons: true),
                      ),
                    ),
                    isCurrentEpisode: false,
                    onFocusChanged: (focused) { if (focused) context.ensureVisible(); },
                  );
                }
                final downloaded = ref.watch(syncedItemProvider(episode)).asData?.value;
                return FocusButton(
                  key: ValueKey(episode.id),
                  onTap: open,
                  onFocusChanged: (focused) { if (focused) context.ensureVisible(); },
                  onLongPress: () => showBottomSheetPill(
                    context: context, item: episode,
                    content: (ctx, controller) => ListView(
                      shrinkWrap: true, controller: controller,
                      children: actions.listTileItems(ctx, useIcons: true),
                    ),
                  ),
                  child: Row(children: [
                    SizedBox(width: 128, height: 80, child: FladderImage(
                      image: episode.images?.primary ?? episode.images?.thumb ?? episode.parentImages?.primary,
                      fit: BoxFit.cover,
                      placeHolder: const Center(child: Icon(Icons.movie_outlined)),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(episode.name, maxLines: 2, overflow: TextOverflow.ellipsis),
                        Text([
                          episode.seasonEpisodeLabel(context.localized),
                          if (episode.overview.runTime != null) episode.overview.runTime!.humanize ?? '',
                        ].join(' · '), maxLines: 1, overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall),
                        if (episode.userData.progress > 0 && episode.userData.progress < 100)
                          LinearProgressIndicator(value: (episode.userData.progress / 100).clamp(0.0, 1.0).toDouble()),
                      ])),
                    if (episode.userData.played) const Icon(Icons.check_circle_outline),
                    if (downloaded?.hasVideoFile == true && downloaded!.videoFile.existsSync()) const Icon(Icons.download_done),
                  ]),
                );
              },
          ),
        ],
      ),
    );
  }
}

/// DetailScaffold owns the vertical scroll position. A second, shrink-wrapped
/// Scrollable can swallow the reveal of a first (or only) special episode.
class LiteDetailGrid extends StatelessWidget {
  const LiteDetailGrid({
    required this.layout,
    required this.tileWidth,
    required this.aspectRatio,
    required this.listExtent,
    required this.itemCount,
    required this.itemKey,
    required this.itemBuilder,
    super.key,
  });

  final LiteLayout layout;
  final double tileWidth;
  final double aspectRatio;
  final double listExtent;
  final int itemCount;
  final Key Function(int) itemKey;
  final Widget Function(BuildContext, int) itemBuilder;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      const gap = 10.0;
      final columns = layout.columns(constraints.maxWidth, tileWidth: tileWidth);
      final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
      final height = layout == LiteLayout.list ? listExtent : width / aspectRatio;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: [
          for (var i = 0; i < itemCount; i++)
            SizedBox(key: itemKey(i), width: width, height: height, child: itemBuilder(context, i)),
        ],
      );
    },
  );
}
