import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:auto_route/auto_route.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:fladder/providers/settings/client_settings_provider.dart';
import 'package:fladder/routes/auto_router.dart';
import 'package:fladder/routes/auto_router.gr.dart';
import 'package:fladder/routes/library_browse_route.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/widgets/navigation_scaffold/components/destination_model.dart';
import 'package:fladder/widgets/navigation_scaffold/components/side_navigation_bar.dart';
import 'package:fladder/widgets/navigation_scaffold/components/top_navigation_bar.dart';
import 'package:fladder/widgets/shared/back_intent_dpad.dart';
import 'package:fladder/widgets/shared/horizontal_list.dart';

class NavigationBody extends ConsumerStatefulWidget {
  final BuildContext parentContext;
  final Widget child;
  final int currentIndex;
  final List<DestinationModel> destinations;
  final String currentLocation;
  final GlobalKey<ScaffoldState> drawerKey;
  const NavigationBody({
    required this.parentContext,
    required this.child,
    required this.currentIndex,
    required this.destinations,
    required this.currentLocation,
    required this.drawerKey,
    super.key,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _NavigationBodyState();
}

class _NavigationBodyState extends ConsumerState<NavigationBody> {
  double currentSideBarWidth = 80;

  @override
  Widget build(BuildContext context) {
    final route = widget.currentLocation;
    final isLibrary = isLibraryPaneRoute(route);
    final hasOverlay = isLibrary || AdaptiveLayout.layoutModeOf(context) == LayoutMode.dual ||
        homeRoutes.any((element) => element.name.contains(context.router.current.name));

    ref.listen(
      clientSettingsProvider,
      (previous, next) {
        if (previous != next) {
          SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
            statusBarIconBrightness: next.statusBarBrightness(context),
          ));
        }
      },
    );

    Widget paddedChild() => MediaQuery(
          data: semiNestedPadding(widget.parentContext, hasOverlay),
          child: widget.child,
        );

    final newTVLayout = AdaptiveLayout.viewSizeOf(context) >= ViewSize.television &&
        ref.watch(clientSettingsProvider.select((value) => value.useTVExpandedLayout));

    final viewSize = AdaptiveLayout.layoutOf(context);
    final hasSidePane = viewSize != ViewSize.phone && !newTVLayout && hasOverlay;
    final selectedIndex = isLibrary ? 0 : widget.currentIndex;
    return BackIntentDpad(
      onControllerBack: (isLibrary || route == FavouritesRoute.name) && hasSidePane ? () => focusLibraryNavigationPane(navBarNode) : null,
      child: FocusTraversalGroup(
        policy: GlobalFallbackTraversalPolicy(fallbackNode: navBarNode),
        child: switch (AdaptiveLayout.layoutOf(context)) {
          ViewSize.phone => paddedChild(),
          ViewSize.tablet => hasOverlay
              ? SideNavigationRail(
                  currentIndex: selectedIndex,
                  destinations: widget.destinations,
                  currentLocation: widget.currentLocation,
                  child: paddedChild(),
                  scaffoldKey: widget.drawerKey,
                )
              : paddedChild(),
          ViewSize.desktop || ViewSize.television => newTVLayout
              ? TopNavigationBar(
                  currentIndex: selectedIndex,
                  destinations: widget.destinations,
                  currentLocation: widget.currentLocation,
                  child: paddedChild(),
                  scaffoldKey: widget.drawerKey,
                )
              : SideNavigationRail(
                  currentIndex: selectedIndex,
                  destinations: widget.destinations,
                  currentLocation: widget.currentLocation,
                  child: paddedChild(),
                  scaffoldKey: widget.drawerKey,
                ),
        },
      ),
    );
  }

  MediaQueryData semiNestedPadding(BuildContext context, bool hasOverlay) {
    final paddingOf = MediaQuery.paddingOf(context);
    final isRTL = Directionality.of(context) == TextDirection.rtl;
    return MediaQuery.of(context).copyWith(
      padding: EdgeInsetsDirectional.only(
        start: isRTL
            ? hasOverlay
                ? 0
                : paddingOf.right
            : hasOverlay
                ? 0
                : paddingOf.left,
        end: isRTL ? paddingOf.left : paddingOf.right,
        top: paddingOf.top,
        bottom: paddingOf.bottom,
      ).resolve(Directionality.of(context)),
    );
  }
}

FocusNode? lastMainFocus;

bool isLibraryPaneRoute(String name) => name == LibraryRoute.name || name == LibraryBrowseRoute.name;

/// Back from library content returns to the definitions in the side pane,
/// without changing the loaded library or losing the current poster position.
bool focusLibraryNavigationPane(FocusNode sidebar) {
  final current = FocusManager.instance.primaryFocus;
  if (current == null || current == sidebar || !sidebar.canRequestFocus ||
      sidebar.context?.mounted != true) return false;
  final group = FocusTraversalGroup.maybeOfNode(sidebar);
  if (group == null || FocusTraversalGroup.maybeOfNode(current) == group) return false;
  lastMainFocus = current;
  sidebar.requestFocus();
  return true;
}

class GlobalFallbackTraversalPolicy extends ReadingOrderTraversalPolicy {
  final FocusNode fallbackNode;

  GlobalFallbackTraversalPolicy({required this.fallbackNode}) : super(requestFocusCallback: railAwareRequestFocus);

  @override
  bool inDirection(FocusNode currentNode, TraversalDirection direction) {
    final isRtl = Directionality.of(currentNode.context!) == TextDirection.rtl;
    final towardsSidebar = isRtl ? TraversalDirection.right : TraversalDirection.left;
    lastMainFocus = null;
    final scope = currentNode.nearestScope;
    if (scope != null) invalidateScopeData(scope);
    final handled = super.inDirection(currentNode, direction);
    if (!handled && direction == towardsSidebar) {
      lastMainFocus = currentNode;

      if (fallbackNode.canRequestFocus && fallbackNode.context?.mounted == true) {
        final cb = FocusTraversalPolicy.defaultTraversalRequestFocusCallback;
        cb(fallbackNode);
        return true;
      }
    }

    return handled;
  }
}
