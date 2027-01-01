import 'package:material_ui/material_ui.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fladder/providers/connectivity_provider.dart';
import 'package:fladder/providers/lite_favorites_policy.dart';
import 'package:fladder/providers/user_provider.dart';
import 'package:fladder/screens/library/library_browse_screen.dart';
import 'package:fladder/screens/syncing/offline_library.dart';

@RoutePage()
class FavouritesScreen extends ConsumerWidget {
  const FavouritesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(offlineStateProvider)) return const OfflineLibrary();
    final revision = ref.watch(liteFavoritesRevisionProvider);
    final userId = ref.watch(userProvider.select((user) => user?.id));
    return LibraryBrowseScreen.favorites(
      key: ValueKey('favorites:$userId:$revision'),
      favoriteRevision: revision,
    );
  }
}
