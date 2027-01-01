import 'package:material_ui/material_ui.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/models/item_base_model.dart';
import 'package:fladder/models/items/season_model.dart';
import 'package:fladder/providers/items/season_details_provider.dart';
import 'package:fladder/providers/user_provider.dart';
import 'package:fladder/screens/details_screens/components/overview_header.dart';
import 'package:fladder/screens/shared/detail_scaffold.dart';
import 'package:fladder/screens/library/lite_season_episode_views.dart';
import 'package:fladder/screens/syncing/widgets/offline_download_button.dart';
import 'package:fladder/screens/shared/media/expanding_text.dart';
import 'package:fladder/screens/shared/media/special_features_row.dart';
import 'package:fladder/util/item_base_model/item_base_model_extensions.dart';
import 'package:fladder/util/list_padding.dart';
import 'package:fladder/util/localization_helper.dart';
import 'package:fladder/util/widget_extensions.dart';
import 'package:fladder/widgets/shared/selectable_icon_button.dart';

class SeasonDetailScreen extends ConsumerStatefulWidget {
  final ItemBaseModel item;
  const SeasonDetailScreen({required this.item, super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SeasonDetailScreenState();
}

class _SeasonDetailScreenState extends ConsumerState<SeasonDetailScreen> {
  StateNotifierProvider<SeasonDetailsNotifier, SeasonModel?> get providerId =>
      seasonDetailsProvider(widget.item.id);

  @override
  Widget build(BuildContext context) {
    final details = ref.watch(providerId);

    return DetailScaffold(
      label: details?.localizedName(context.localized) ?? "",
      windowTitle: details?.windowTitle(context.localized),
      item: details,
      actions: (context) => details?.generateActions(context, ref, exclude: {
        ItemActions.details,
      }),
      onRefresh: () async {
        await ref.read(providerId.notifier).fetchDetails(widget.item.id);
      },
      backDrops: details?.parentImages,
      content: (context, padding) => details != null
          ? [
              OverviewHeader(
                name: details.seriesName,
                image: details.parentImages,
                padding: padding,
                minHeight: (MediaQuery.sizeOf(context).height * 0.48).clamp(130.0, 420.0).toDouble(),
                subTitle: details.localizedName(context.localized),
                onTitleClicked: () => details.parentBaseModel.navigateTo(context),
                downloadButton: OfflineDownloadButton(item: details),
                productionYear: details.overview.productionYear?.toString(),
                officialRating: details.overview.parentalRating,
                centerButtons: SelectableIconButton(
                  onPressed: () async =>
                      await ref.read(userProvider.notifier).markAsPlayed(!details.userData.played, details.id),
                  selected: details.userData.played,
                  selectedIcon: IconsaxPlusBold.tick_circle,
                  icon: IconsaxPlusLinear.tick_circle,
                ),
              ),
              if (details.overview.summary.isNotEmpty)
                ExpandingText(
                  text: details.overview.summary,
                ).padding(padding),
              if (details.episodes.isNotEmpty)
                LiteEpisodes(episodes: details.episodes, padding: padding),
              if (details.specialFeatures.isNotEmpty)
                SpecialFeaturesRow(
                    contentPadding: padding,
                    label: context.localized.specialFeature(details.specialFeatures.length),
                    specialFeatures: details.specialFeatures),
            ].addPadding(const EdgeInsets.symmetric(vertical: 16))
          : [],
    );
  }
}
