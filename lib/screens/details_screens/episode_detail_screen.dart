import 'package:material_ui/material_ui.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/models/item_base_model.dart';
import 'package:fladder/models/items/episode_model.dart';
import 'package:fladder/providers/items/episode_details_provider.dart';
import 'package:fladder/providers/user_provider.dart';
import 'package:fladder/screens/details_screens/components/media_stream_information.dart';
import 'package:fladder/screens/details_screens/components/overview_header.dart';
import 'package:fladder/screens/shared/detail_scaffold.dart';
import 'package:fladder/screens/syncing/widgets/offline_download_button.dart';
import 'package:fladder/screens/shared/media/components/media_play_button.dart';
import 'package:fladder/screens/shared/media/expanding_text.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/item_base_model/item_base_model_extensions.dart';
import 'package:fladder/util/item_base_model/play_item_helpers.dart';
import 'package:fladder/util/localization_helper.dart';
import 'package:fladder/util/list_padding.dart';
import 'package:fladder/util/router_extension.dart';
import 'package:fladder/util/widget_extensions.dart';
import 'package:fladder/widgets/shared/selectable_icon_button.dart';

class EpisodeDetailScreen extends ConsumerStatefulWidget {
  final ItemBaseModel item;
  const EpisodeDetailScreen({required this.item, super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends ConsumerState<EpisodeDetailScreen> {
  StateNotifierProvider<EpisodeDetailsProvider, EpisodeDetailModel> get providerInstance =>
      episodeDetailsProvider(widget.item.id);

  @override
  Widget build(BuildContext context) {
    final details = ref.watch(providerInstance);
    final episodeDetails = details.episode ?? (widget.item is EpisodeModel ? widget.item as EpisodeModel : null);
    final wrapAlignment =
        AdaptiveLayout.viewSizeOf(context) != ViewSize.phone ? WrapAlignment.start : WrapAlignment.center;

    return DetailScaffold(
      label: widget.item.name,
      windowTitle: widget.item.windowTitle(context.localized),
      item: episodeDetails,
      actions: (context) => episodeDetails?.generateActions(
        context,
        ref,
        exclude: {
          if (details.series == null) ItemActions.openShow,
          ItemActions.details,
          ItemActions.play,
          ItemActions.playFromStart,
          ItemActions.setFavorite,
        },
        onDeleteSuccesFully: (item) {
          if (context.mounted) {
            context.router.popBack();
          }
        },
      ),
      onRefresh: () async => await ref.read(providerInstance.notifier).fetchDetails(widget.item),
      backDrops: (episodeDetails?.images?.randomBackDrop != null) ? episodeDetails?.images : details.series?.images ?? episodeDetails?.parentImages,
      content: (detailsContext, padding) => episodeDetails != null
          ? [
              OverviewHeader(
                name: details.series?.name ?? episodeDetails.seriesName ?? episodeDetails.name,
                image: details.series?.images ?? episodeDetails.parentImages,
                mainButton: episodeDetails.playAble
                    ? MediaPlayButton(
                        item: episodeDetails,
                        onPressed: (restart) async {
                          await episodeDetails.play(
                            detailsContext,
                            ref,
                            startPosition: restart ? Duration.zero : null,
                          );
                          ref.read(providerInstance.notifier).fetchDetails(widget.item);
                        },
                        onLongPressed: (restart) async {
                          await episodeDetails.play(
                            detailsContext,
                            ref,
                            showPlaybackOption: true,
                            startPosition: restart ? Duration.zero : null,
                          );
                          ref.read(providerInstance.notifier).fetchDetails(widget.item);
                        },
                      )
                    : null,
                downloadButton: OfflineDownloadButton(item: episodeDetails),
                centerButtons: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: wrapAlignment,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SelectableIconButton(
                      onPressed: () async {
                        await ref
                            .read(userProvider.notifier)
                            .markAsPlayed(!(episodeDetails.userData.played), episodeDetails.id);
                      },
                      selected: episodeDetails.userData.played,
                      selectedIcon: IconsaxPlusBold.tick_circle,
                      icon: IconsaxPlusLinear.tick_circle,
                    ),
                  ].nonNulls.toList(),
                ),
                padding: padding,
                subTitle: episodeDetails.detailedName(detailsContext.localized),
                onTitleClicked: () => details.series?.navigateTo(detailsContext),
                runTime: episodeDetails.overview.runTime,
                officialRating: episodeDetails.overview.parentalRating,
                versionOnly: true,
                mediaStreamHelper: episodeDetails.mediaStreams.versionStreams.length > 1
                    ? MediaStreamHelper(
                        mediaStream: episodeDetails.mediaStreams,
                        onItemChanged: (changed) {
                          final updateEpisode = episodeDetails.copyWith(
                            mediaStreams: changed,
                          );
                          ref.read(providerInstance.notifier).updateEpisode(updateEpisode);
                        },
                      )
                    : null,
              ),
              if (episodeDetails.overview.summary.isNotEmpty == true)
                ExpandingText(
                  text: episodeDetails.overview.summary,
                ).padding(padding),
            ].addPadding(const EdgeInsets.symmetric(vertical: 16))
          : [],
    );
  }
}
