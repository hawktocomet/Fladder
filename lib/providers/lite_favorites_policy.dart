import 'package:flutter_riverpod/legacy.dart';

import 'package:fladder/models/item_base_model.dart';
import 'package:fladder/jellyfin/jellyfin_open_api.enums.swagger.dart';

const liteFavoriteKinds = [BaseItemKind.movie, BaseItemKind.series];

/// The video Favorites destination bookmarks whole works, never seasons or
/// episodes. Existing Jellyfin favorite flags are not deleted or migrated.
bool liteFavoriteEligible(ItemBaseModel item) =>
    item.type == FladderItemType.movie ||
    item.type == FladderItemType.series ||
    liteFavoriteKinds.contains(item.jellyType);

bool liteEpisodeOrSeason(ItemBaseModel item) =>
    item.type == FladderItemType.episode || item.type == FladderItemType.season ||
    item.jellyType == BaseItemKind.episode || item.jellyType == BaseItemKind.season;

final liteFavoritesRevisionProvider = StateProvider<int>((ref) => 0);
