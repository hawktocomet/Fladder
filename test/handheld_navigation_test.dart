import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout_model.dart';
import 'package:fladder/util/poster_defaults.dart';
import 'package:fladder/widgets/shared/ensure_visible.dart';
import 'package:fladder/widgets/shared/back_intent_dpad.dart';
import 'package:fladder/widgets/navigation_scaffold/components/navigation_body.dart';
import 'package:fladder/routes/auto_router.gr.dart';
import 'package:fladder/routes/library_browse_route.dart';
import 'package:fladder/widgets/shared/focus_row.dart';
import 'package:fladder/widgets/shared/detail_page_focus.dart';
import 'package:fladder/widgets/shared/grid_focus_traveler.dart';
import 'package:fladder/widgets/navigation_scaffold/components/navigation_button.dart';
import 'package:fladder/providers/lite_browse_preferences.dart';
import 'package:fladder/screens/library/lite_season_episode_views.dart';

Widget harness(Widget child) => ProviderScope(
  child: MaterialApp(
    home: AdaptiveLayout(
      data: const AdaptiveLayoutModel(
        viewSize: ViewSize.phone,
        layoutMode: LayoutMode.single,
        inputDevice: InputDevice.dPad,
        platform: TargetPlatform.android,
        isDesktop: false,
        posterDefaults: PosterDefaults(size: 250, ratio: 0.7),
        controller: {},
        sideBarWidth: 0,
        topBarHeight: 0,
        statusBarHeight: 0,
      ),
      child: Scaffold(body: child),
    ),
  ),
);

void main() {
  test('only library routes expose the library pane back action', () {
    expect(isLibraryPaneRoute(LibraryRoute.name), isTrue);
    expect(isLibraryPaneRoute(LibraryBrowseRoute.name), isTrue);
    expect(isLibraryPaneRoute(DetailsRoute.name), isFalse);
    expect(isLibraryPaneRoute(SettingsRoute.name), isFalse);
  });

  testWidgets('B and Android controller Escape focus the side pane without changing route', (tester) async {
    final sidebar = FocusNode(debugLabel: 'library navigation');
    final downloads = FocusNode(debugLabel: 'downloads navigation');
    final poster = FocusNode(debugLabel: 'poster');
    addTearDown(() {
      lastMainFocus = null;
      sidebar.dispose();
      downloads.dispose();
      poster.dispose();
    });
    await tester.pumpWidget(harness(
      BackIntentDpad(
        onControllerBack: () => focusLibraryNavigationPane(sidebar),
        child: Row(
          children: [
            FocusTraversalGroup(
              policy: ReadingOrderTraversalPolicy(),
              child: Column(children: [
                TextButton(focusNode: sidebar, onPressed: () {}, child: const Text('Library')),
                TextButton(focusNode: downloads, onPressed: () {}, child: const Text('Downloads')),
              ]),
            ),
            FocusTraversalGroup(
              policy: ReadingOrderTraversalPolicy(),
              child: TextButton(focusNode: poster, onPressed: () {}, child: const Text('Movie')),
            ),
          ],
        ),
      ),
    ));
    for (final key in [LogicalKeyboardKey.gameButtonB, LogicalKeyboardKey.escape]) {
      poster.requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(key);
      await tester.pumpAndSettle();
      expect(sidebar.hasFocus, isTrue);
      expect(lastMainFocus, same(poster));
      expect(find.text('Movie'), findsOneWidget);
      expect(focusLibraryNavigationPane(sidebar), isFalse);
    }
    downloads.requestFocus();
    await tester.pumpAndSettle();
    expect(focusLibraryNavigationPane(sidebar), isFalse);
    expect(downloads.hasFocus, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('reveal moves the minimum distance and leaves visible targets alone', () {
    expect(nearestRevealOffset(100, 250, 20), 100);
    expect(nearestRevealOffset(100, 550, 250), 250);
    expect(nearestRevealOffset(400, 200, -100), 200);
    expect(nearestRevealOffset(100, 20, 300), 100);
  });

  testWidgets('wrapped detail actions follow their spatial positions', (tester) async {
    final nodes = List.generate(4, (i) => FocusNode(debugLabel: 'action $i'));
    addTearDown(() { for (final n in nodes) { n.dispose(); } });
    await tester.pumpWidget(harness(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 220,
          child: FocusRow(
            child: Wrap(
              children: [
                for (var i = 0; i < nodes.length; i++)
                  SizedBox(
                    width: 100,
                    height: 64,
                    child: TextButton(
                      focusNode: nodes[i],
                      onPressed: () {},
                      child: Text('Action $i'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ));
    nodes[0].requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(nodes[1].hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(nodes[3].hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(nodes[1].hasFocus, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('episode focus can return from a lower synopsis to playback actions', (tester) async {
    final play = FocusNode(debugLabel: 'Play');
    final overview = FocusNode(debugLabel: 'Overview');
    final scroll = ScrollController();
    addTearDown(() {
      play.dispose();
      overview.dispose();
      scroll.dispose();
    });
    await tester.pumpWidget(harness(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 300,
          height: 240,
          child: DetailPageFocus(
            controller: scroll,
            child: SingleChildScrollView(
              controller: scroll,
              child: Column(
                children: [
                  FocusRow(child: TextButton(focusNode: play, onPressed: () {}, child: const Text('Play'))),
                  const SizedBox(height: 360),
                  SizedBox(
                    height: 80,
                    child: TextButton(focusNode: overview, onPressed: () {}, child: const Text('Overview')),
                  ),
                  const SizedBox(height: 350),
                ],
              ),
            ),
          ),
        ),
      ),
    ));
    play.requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(overview.hasFocus, isTrue);
    expect(scroll.offset, greaterThan(0));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(overview.hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(play.hasFocus, isTrue);
    // Nearest-edge reveal can leave harmless button padding above the viewport.
    // What matters is that the focused Play label is wholly visible, not that
    // the scroll position is exactly zero.
    final viewport = tester.getRect(find.byType(SingleChildScrollView));
    final playLabel = tester.getRect(find.text('Play'));
    expect(playLabel.top, greaterThanOrEqualTo(viewport.top));
    expect(playLabel.bottom, lessThanOrEqualTo(viewport.bottom));
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('navigation button uses only the rounded custom focus overlay', (tester) async {
    await tester.pumpWidget(harness(NavigationButton(
      label: 'Library',
      selectedIcon: const Icon(Icons.video_library),
      icon: const Icon(Icons.video_library_outlined),
      selected: true,
      compactRail: true,
      onPressed: () {},
    )));
    final ink = tester.widget<InkWell>(find.byType(InkWell));
    expect(ink.borderRadius, BorderRadius.circular(16));
    expect(ink.overlayColor?.resolve({WidgetState.focused}), Colors.transparent);
    expect(ink.overlayColor?.resolve({WidgetState.hovered}), Colors.transparent);
    expect(ink.overlayColor?.resolve({WidgetState.pressed}), Colors.transparent);
  });

  testWidgets('detail scope recovers focus after asynchronous content loads', (tester) async {
    final scroll = ScrollController();
    final first = FocusNode(debugLabel: 'First');
    addTearDown(() {
      scroll.dispose();
      first.dispose();
    });
    late StateSetter update;
    var loaded = false;
    await tester.pumpWidget(harness(DetailPageFocus(
      controller: scroll,
      child: SingleChildScrollView(
        controller: scroll,
        child: StatefulBuilder(builder: (context, setState) {
          update = setState;
          return loaded
              ? TextButton(focusNode: first, onPressed: () {}, child: const Text('First'))
              : const SizedBox(height: 80);
        }),
      ),
    )));
    await tester.pumpAndSettle();
    update(() => loaded = true);
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(first.hasFocus, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('detail navigation skips absent overview and wins over a child arrow handler', (tester) async {
    final scroll = ScrollController();
    final action = FocusNode(debugLabel: 'Download');
    final episode = FocusNode(debugLabel: 'Episode 1');
    addTearDown(() {
      scroll.dispose();
      action.dispose();
      episode.dispose();
    });
    await tester.pumpWidget(harness(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          height: 220,
          width: 300,
          child: DetailPageFocus(
            controller: scroll,
            child: SingleChildScrollView(
              controller: scroll,
              child: Column(children: [
                Focus(
                  canRequestFocus: false,
                  onKeyEvent: (_, event) => event.logicalKey == LogicalKeyboardKey.arrowDown
                      ? KeyEventResult.handled : KeyEventResult.ignored,
                  child: TextButton(focusNode: action, onPressed: () {}, child: const Text('Download')),
                ),
                // No overview/focus node between the header and first episode.
                const SizedBox(height: 240),
                TextButton(focusNode: episode, onPressed: () {}, child: const Text('Episode 1')),
              ]),
            ),
          ),
        ),
      ),
    ));
    action.requestFocus();
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(episode.hasFocus, isTrue);
    expect(scroll.offset, greaterThan(0));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(action.hasFocus, isTrue);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  for (final count in [1, 12]) {
    testWidgets('first episode is visible and reachable in a $count-item detail list', (tester) async {
      final header = FocusNode(debugLabel: 'Layout');
      final nodes = List.generate(count, (i) => FocusNode(debugLabel: 'Episode $i'));
      final scroll = ScrollController();
      addTearDown(() {
        header.dispose();
        scroll.dispose();
        for (final node in nodes) { node.dispose(); }
      });
      await tester.pumpWidget(harness(
        Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: 300,
            height: 220,
            child: DetailPageFocus(
              controller: scroll,
              child: SingleChildScrollView(
                controller: scroll,
                child: Column(children: [
                  TextButton(focusNode: header, onPressed: () {}, child: const Text('Layout')),
                  const SizedBox(height: 220),
                  LiteDetailGrid(
                    layout: LiteLayout.list,
                    tileWidth: 230,
                    aspectRatio: 1.6,
                    listExtent: 88,
                    itemCount: count,
                    itemKey: (index) => ValueKey(index),
                    itemBuilder: (context, index) => TextButton(
                      focusNode: nodes[index],
                      onPressed: () {},
                      child: Text('Episode $index'),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        ),
      ));
      expect(find.byType(Scrollable), findsOneWidget);
      header.requestFocus();
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(nodes.first.hasFocus, isTrue);
      final viewport = tester.getRect(find.byType(SingleChildScrollView));
      final episode = tester.getRect(find.text('Episode 0'));
      expect(episode.top, greaterThanOrEqualTo(viewport.top));
      expect(episode.bottom, lessThanOrEqualTo(viewport.bottom));
      if (count > 1) {
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
        await tester.pumpAndSettle();
        expect(nodes[1].hasFocus, isTrue);
        await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
        await tester.pumpAndSettle();
        expect(nodes[0].hasFocus, isTrue);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(header.hasFocus, isTrue);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('library grid stays still for visible moves and scrolls by one row at its edge', (tester) async {
    final nodes = List.generate(24, (i) => FocusNode(debugLabel: 'poster $i'));
    final scroll = ScrollController();
    addTearDown(() {
      scroll.dispose();
      for (final n in nodes) { n.dispose(); }
    });
    await tester.pumpWidget(harness(
      Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 300,
          height: 300,
          child: CustomScrollView(
            controller: scroll,
            scrollCacheExtent: const ScrollCacheExtent.pixels(600),
            slivers: [
              GridFocusTraveler(
                itemCount: nodes.length,
                crossAxisCount: 3,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisExtent: 100,
                ),
                itemBuilder: (context, selected, index) => TextButton(
                  focusNode: nodes[index],
                  onPressed: () {},
                  child: Text('Poster $index'),
                ),
              ),
            ],
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(nodes[0].hasFocus, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.pumpAndSettle();
    expect(nodes[1].hasFocus, isTrue);
    for (final index in [4, 7]) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(nodes[index].hasFocus, isTrue);
      expect(scroll.offset, closeTo(0, 1));
    }
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(nodes[10].hasFocus, isTrue);
    expect(scroll.offset, closeTo(100, 1));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pumpAndSettle();
    expect(nodes[7].hasFocus, isTrue);
    expect(scroll.offset, closeTo(100, 1));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
