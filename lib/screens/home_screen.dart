import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:iconsax_plus/iconsax_plus.dart';

import 'package:fladder/models/settings/client_settings_model.dart';
import 'package:fladder/providers/connectivity_provider.dart';
import 'package:fladder/providers/sync_provider.dart';
import 'package:fladder/routes/auto_router.gr.dart';
import 'package:fladder/screens/shared/fladder_notification_overlay.dart';
import 'package:fladder/screens/shared/global_hotkeys.dart';
import 'package:fladder/util/localization_helper.dart';
import 'package:fladder/widgets/keyboard/slide_in_keyboard.dart';
import 'package:fladder/widgets/navigation_scaffold/components/destination_model.dart';
import 'package:fladder/widgets/navigation_scaffold/navigation_scaffold.dart';

enum HomeTabs {
  library,
  sync,
  favorites,
  seerr,
  dashboard; // Retained for the inactive upstream dashboard widgets.

  const HomeTabs();

  IconData get icon => switch (this) {
    HomeTabs.dashboard => IconsaxPlusLinear.home_1,
    HomeTabs.library => IconsaxPlusLinear.book,
    HomeTabs.favorites => IconsaxPlusLinear.heart,
    HomeTabs.seerr => IconsaxPlusLinear.discover_1,
    HomeTabs.sync => IconsaxPlusLinear.cloud,
  };

  IconData get selectedIcon => switch (this) {
    HomeTabs.dashboard => IconsaxPlusBold.home_1,
    HomeTabs.library => IconsaxPlusBold.book,
    HomeTabs.favorites => IconsaxPlusBold.heart,
    HomeTabs.seerr => IconsaxPlusBold.discover,
    HomeTabs.sync => IconsaxPlusBold.cloud,
  };

  Future navigate(BuildContext context) {
    final route = switch (this) {
      HomeTabs.dashboard => const LibraryRoute(),
      HomeTabs.library => const LibraryRoute(),
      HomeTabs.favorites => const FavouritesRoute(),
      HomeTabs.seerr => const SeerrRoute(),
      HomeTabs.sync => const SyncedRoute(),
    };
    context.router
        .innerRouterOf<StackRouter>(HomeRoute.name)
        ?.popUntil((page) => page.settings.name == LibraryRoute.name || page.settings.name == route.routeName);
    return context.router.navigate(route);
  }

  String label(BuildContext context) => switch (this) {
    HomeTabs.dashboard => context.localized.dashboard,
    HomeTabs.library => context.localized.library(1),
    HomeTabs.favorites => context.localized.favorites,
    HomeTabs.seerr => 'Seerr',
    HomeTabs.sync => context.localized.sync,
  };
}

@RoutePage()
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final offline = ref.watch(offlineStateProvider);
    final destinations = [
      DestinationModel(
        label: offline ? '${context.localized.offline} ${context.localized.library(1)}' : context.localized.library(1),
        icon: Icon(offline ? HomeTabs.sync.icon : HomeTabs.library.icon),
        selectedIcon: Icon(HomeTabs.library.selectedIcon),
        route: const LibraryRoute(),
        action: () => HomeTabs.library.navigate(context),
      ),
      if (!offline)
        DestinationModel(
          label: context.localized.favorites,
          icon: Icon(HomeTabs.favorites.icon),
          selectedIcon: Icon(HomeTabs.favorites.selectedIcon),
          route: const FavouritesRoute(),
          action: () => HomeTabs.favorites.navigate(context),
        ),
      if (!offline && !kIsWeb)
        DestinationModel(
          label: context.localized.downloadsTitle,
          icon: Icon(HomeTabs.sync.icon),
          selectedIcon: Icon(HomeTabs.sync.selectedIcon),
          route: const SyncedRoute(),
          action: () => HomeTabs.sync.navigate(context),
          badge: Consumer(
            builder: (context, ref, child) {
              final length = ref.watch(activeDownloadTasksProvider.select((value) => value.length));
              return length != 0
                  ? CircleAvatar(radius: 10, child: FittedBox(child: Text(length.toString())))
                  : const SizedBox.shrink();
            },
          ),
        ),
    ];
    return NotificationManagerInitializer(
      child: GlobalHotkeys(
        enabledHotkeys: GlobalHotKeys.values.where((key) => key != GlobalHotKeys.search && key != GlobalHotKeys.toggleSideBar).toSet(),
        child: HeroControllerScope(
          controller: HeroController(),
          child: AutoRouter(
            builder: (context, child) {
              return CustomKeyboardWrapper(
                child: NavigationScaffold(
                  destinations: destinations,
                  currentRouteName: context.router.current.name,
                  nestedChild: child,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
