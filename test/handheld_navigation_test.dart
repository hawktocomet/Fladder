import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout_model.dart';
import 'package:fladder/util/poster_defaults.dart';
import 'package:fladder/widgets/shared/ensure_visible.dart';
import 'package:fladder/widgets/shared/focus_row.dart';
import 'package:fladder/widgets/shared/grid_focus_traveler.dart';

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
