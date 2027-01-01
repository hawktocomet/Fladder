import 'package:material_ui/material_ui.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/models/item_base_model.dart';
import 'package:fladder/models/items/series_model.dart';
import 'package:fladder/providers/items/series_details_provider.dart';
import 'package:fladder/providers/user_provider.dart';
import 'package:fladder/screens/details_screens/components/media_stream_information.dart';
import 'package:fladder/screens/details_screens/components/overview_header.dart';
import 'package:fladder/screens/shared/detail_scaffold.dart';
import 'package:fladder/screens/syncing/widgets/offline_download_button.dart';
import 'package:fladder/screens/shared/media/components/media_play_button.dart';
import 'package:fladder/screens/shared/media/expanding_text.dart';
import 'package:fladder/screens/library/lite_season_episode_views.dart';
import 'package:fladder/screens/shared/media/special_features_row.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/item_base_model/item_base_model_extensions.dart';
import 'package:fladder/util/item_base_model/play_item_helpers.dart';
import 'package:fladder/util/list_padding.dart';
import 'package:fladder/util/localization_helper.dart';
import 'package:fladder/util/router_extension.dart';
import 'package:fladder/widgets/shared/ensure_visible.dart';
import 'package:fladder/widgets/shared/item_actions.dart';
import 'package:fladder/widgets/shared/selectable_icon_button.dart';

class SeriesDetailScreen extends ConsumerStatefulWidget {
  final ItemBaseModel item;
  const SeriesDetailScreen({required this.item, super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SeriesDetailScreenState();
}

class _SeriesDetailScreenState extends ConsumerState<SeriesDetailScreen> {
  StateNotifierProvider<SeriesDetailViewNotifier, SeriesModel?> get providerId =>
      seriesDetailsProvider(widget.item.id);

  @override
  Widget build(BuildContext context) {
    final details = ref.watch(providerId);
    final wrapAlignment =
        AdaptiveLayout.viewSizeOf(context) != ViewSize.phone ? WrapAlignment.start : WrapAlignment.center;

    final currentEpisode = details?.nextUp;

    return DetailScaffold(
      label: details?.name ?? "",
      item: details,
      actions: (context) => details?.generateActions(
        context,
        ref,
        exclude: {
          ItemActions.play,
          ItemActions.playFromStart,
          ItemActions.details,
        },
        onDeleteSuccesFully: (item) {
          if (context.mounted) {
            context.router.popBack();
          }
        },
      ),
      onRefresh: () => ref.read(providerId.notifier).fetchDetails(widget.item),
      backDrops: details?.images,
      content: (detailsContext, padding) => details != null
          ? [
              OverviewHeader(
                name: details.name,
                image: details.images,
                mainButton: currentEpisode != null
                    ? MediaPlayButton(
                        item: currentEpisode,
                        onPressed: (restart) async {
                          await currentEpisode.play(
                            detailsContext,
                            ref,
                            startPosition: restart ? Duration.zero : null,
                          );
                          ref.read(providerId.notifier).fetchDetails(widget.item);
                        },
                        onLongPressed: (restart) async {
                          await currentEpisode.play(
                            detailsContext,
                            ref,
                            showPlaybackOption: true,
                            startPosition: restart ? Duration.zero : null,
                          );
                          ref.read(providerId.notifier).fetchDetails(widget.item);
                        },
                      )
                    : null,
                downloadButton: OfflineDownloadButton(item: details),
                centerButtons: Wrap(
                  spacing: 4,
                  runSpacing: 4,
                  alignment: wrapAlignment,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SelectableIconButton(
                      onPressed: () async {
                        await ref.read(userProvider.notifier).setAsFavorite(!details.userData.isFavourite, details.id);
                      },
                      selected: details.userData.isFavourite,
                      selectedIcon: IconsaxPlusBold.heart,
                      icon: IconsaxPlusLinear.heart,
                    ),
                    SelectableIconButton(
                      onPressed: () async {
                        await ref.read(userProvider.notifier).markAsPlayed(!details.userData.played, details.id);
                      },
                      selected: details.userData.played,
                      selectedIcon: IconsaxPlusBold.tick_circle,
                      icon: IconsaxPlusLinear.tick_circle,
                    ),
                  ],
                ),
                padding: padding,
                productionYear: details.overview.yearAired?.toString(),
                officialRating: details.overview.parentalRating,
                versionOnly: true,
                mediaStreamHelper: (currentEpisode?.mediaStreams.versionStreams.length ?? 0) > 1
                    ? MediaStreamHelper(
                        mediaStream: currentEpisode!.mediaStreams,
                        onItemChanged: (changed) {
                          final updateEpisode = currentEpisode.copyWith(
                            mediaStreams: changed,
                          );
                          ref.read(providerId.notifier).updateEpisodeInfo(updateEpisode);
                        },
                      )
                    : null,
              ),
              if (details.overview.summary.isNotEmpty)
                Padding(
                  padding: padding,
                  child: Builder(builder: (context) {
                    return ExpandingText(
                      text: details.overview.summary,
                      onFocusChange: (onFocus) {
                        if (onFocus) {
                          context.ensureVisible(alignment: 1);
                        }
                      },
                    );
                  }),
                ),
              if (details.seasons?.isNotEmpty ?? false)
                LiteSeasons(seasons: details.seasons!, padding: padding),
              // Some servers expose episodes without season containers.
              if ((details.seasons?.isEmpty ?? true) && (details.availableEpisodes?.isNotEmpty ?? false))
                LiteEpisodes(episodes: details.availableEpisodes!, padding: padding),
              if (details.specialFeatures?.isNotEmpty ?? false)
                SpecialFeaturesRow(
                    contentPadding: padding,
                    label: detailsContext.localized.specialFeature(details.specialFeatures?.length ?? 2),
                    specialFeatures: details.specialFeatures ?? []),
            ].addPadding(const EdgeInsets.symmetric(vertical: 16))
          : [],
    );
  }
}
