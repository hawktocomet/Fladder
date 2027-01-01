import 'package:chopper/chopper.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'package:fladder/jellyfin/jellyfin_open_api.enums.swagger.dart';
import 'package:fladder/models/item_base_model.dart';
import 'package:fladder/models/items/item_shared_models.dart';
import 'package:fladder/models/items/overview_model.dart';
import 'package:fladder/models/view_model.dart';
import 'package:fladder/models/views_model.dart';
import 'package:fladder/models/library_search/library_search_model.dart';
import 'package:fladder/providers/api_provider.dart';
import 'package:fladder/providers/connectivity_provider.dart';
import 'package:fladder/providers/views_provider.dart';
import 'package:fladder/providers/library_search_provider.dart';
import 'package:fladder/providers/lite_browse_preferences.dart';
import 'package:fladder/providers/lite_favorites_policy.dart';
import 'package:fladder/providers/shared_provider.dart';
import 'package:fladder/providers/service_provider.dart';
import 'package:fladder/providers/sync/sync_provider_helpers.dart';
import 'package:fladder/l10n/generated/app_localizations.dart';
import 'package:fladder/localization_delegates.dart';
import 'package:fladder/routes/library_browse_route.dart';
import 'package:fladder/screens/library/library_browse_screen.dart';
import 'package:fladder/screens/library/library_screen.dart';
import 'package:fladder/util/focus_provider.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout.dart';
import 'package:fladder/util/adaptive_layout/adaptive_layout_model.dart';
import 'package:fladder/util/poster_defaults.dart';

// A virtual movie-library root where the actual movies belong to descendant
// folders. This reproduces the reported symptom: non-recursive browsing is
// empty even though a recursive search can find the titles.
class NestedMovieLibraryService implements JellyService {
  final List<Map<Symbol, dynamic>> calls = [];
  final items = [movie('nested-1'), movie('nested-2')];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #itemsGet) {
      throw StateError('Unexpected library call: ${invocation.memberName}');
    }
    final request = invocation.namedArguments;
    calls.add(request);
    final validBrowse = request[#parentId] == 'movies' &&
        request[#recursive] == true &&
        request[#searchTerm] == null &&
        (request[#includeItemTypes] as List?)?.contains(BaseItemKind.movie) == true;
    return Future<Response<ServerQueryResult>>.value(
      validBrowse ? page(items, items.length) : page([], 0),
    );
  }
}

class RecordingLibraryService implements JellyService {
  final List<Map<Symbol, dynamic>> calls = [];
  final List<Response<ServerQueryResult>> replies;
  RecordingLibraryService(this.replies);

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName != #itemsGet) {
      throw StateError('Browsing must not call ${invocation.memberName}');
    }
    calls.add(invocation.namedArguments);
    return Future<Response<ServerQueryResult>>.value(replies.removeAt(0));
  }
}

ItemBaseModel movie(String id, {BaseItemKind kind = BaseItemKind.movie}) => ItemBaseModel(
  name: 'Movie $id',
  id: id,
  overview: const OverviewModel(),
  parentId: 'movies',
  playlistId: null,
  images: null,
  childCount: 0,
  primaryRatio: null,
  userData: const UserData(),
  canDownload: true,
  canDelete: false,
  jellyType: kind,
);

Response<ServerQueryResult> page(List<ItemBaseModel> items, int total) =>
    Response(http.Response('', 200), ServerQueryResult(items: items, totalRecordCount: total));

class StartupViewsNotifier extends ViewsNotifier {
  StartupViewsNotifier(super.ref);

  @override
  Future<ViewsModel?> fetchViews() async {
    state = ViewsModel(views: [
      ViewModel.createEmpty('first-library', CollectionType.movies).copyWith(name: 'First movies'),
      ViewModel.createEmpty('second-library', CollectionType.tvshows).copyWith(name: 'Second shows'),
    ]);
    return state;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final view = ViewModel.createEmpty('movies', CollectionType.movies).copyWith(name: 'Movies');
  const key = ValueKey('movies');

  ProviderContainer setup(RecordingLibraryService api) {
    final container = ProviderContainer(overrides: [jellyApiProvider.overrideWithValue(api)]);
    final subscription = container.listen(librarySearchProvider(key), (_, _) {});
    addTearDown(() {
      subscription.close();
      container.dispose();
    });
    return container;
  }

  test('opening a movie library lists movies throughout the selected library', () async {
    final api = RecordingLibraryService([page([movie('1'), movie('2')], 2)]);
    final container = setup(api);
    final provider = librarySearchProvider(key);
    final notifier = container.read(provider.notifier);
    await notifier.initBrowse(view);
    final state = container.read(provider);

    expect(api.calls, hasLength(1));
    final request = api.calls.single;
    expect(request[#parentId], 'movies');
    expect(request[#recursive], true);
    expect(request[#searchTerm], isNull);
    expect(request[#includeItemTypes], [BaseItemKind.movie]);
    expect(request[#isFavorite], isNull);
    expect(state.posters.map((item) => item.id), ['1', '2']);
    expect(state.posters.hideEmptyChildren(state.filters.hideEmptyShows), hasLength(2));
    expect(state.loading, false);
    expect(state.allDoneFetching, true);
  });

  test('scrolling fetches the next page in the same library', () async {
    final api = RecordingLibraryService([page([movie('1')], 2), page([movie('2')], 2)]);
    final container = setup(api);
    final provider = librarySearchProvider(key);
    final notifier = container.read(provider.notifier);
    await notifier.initBrowse(view);
    await notifier.loadMore();

    expect(api.calls.map((request) => request[#parentId]), ['movies', 'movies']);
    expect(api.calls.map((request) => request[#startIndex]), [0, 1]);
    expect(container.read(provider).posters.map((item) => item.id), ['1', '2']);
    expect(container.read(provider).allDoneFetching, true);
  });

  test('server failure is not treated as an empty library and refresh can recover', () async {
    final api = RecordingLibraryService([Response(http.Response('', 503), null), page([movie('1')], 1)]);
    final container = setup(api);
    final provider = librarySearchProvider(key);
    final notifier = container.read(provider.notifier);
    await notifier.initBrowse(view);

    expect(notifier.browseFailed, true);
    expect(container.read(provider).loading, false);
    await notifier.initBrowse(view);
    expect(notifier.browseFailed, false);
    expect(container.read(provider).posters, hasLength(1));
  });

  test('an empty successful library stops pagination after a scoped fallback', () async {
    final api = RecordingLibraryService([page([], 0), page([], 0)]);
    final container = setup(api);
    final provider = librarySearchProvider(key);
    final notifier = container.read(provider.notifier);
    await notifier.initBrowse(view);
    await notifier.loadMore();

    expect(notifier.browseFailed, false);
    expect(container.read(provider).allDoneFetching, true);
    expect(api.calls, hasLength(2));
    expect(api.calls.last[#parentId], 'movies');
    expect(api.calls.last[#recursive], true);
    expect(api.calls.last[#includeItemTypes], isNull);
  });

  test('typed empty results retry recursively without a type filter, then paginate the same way', () async {
    final api = RecordingLibraryService([page([], 0), page([movie('1')], 2), page([movie('2')], 2)]);
    final container = setup(api);
    final provider = librarySearchProvider(key);
    await container.read(provider.notifier).initBrowse(view);
    await container.read(provider.notifier).loadMore();

    expect(api.calls.map((request) => request[#parentId]), ['movies', 'movies', 'movies']);
    expect(api.calls.map((request) => request[#searchTerm]), [null, null, null]);
    expect(api.calls.map((request) => request[#includeItemTypes]), [[BaseItemKind.movie], null, null]);
    expect(api.calls.map((request) => request[#startIndex]), [0, 0, 1]);
    expect(container.read(provider).posters.map((item) => item.id), ['1', '2']);
  });

  test('TV libraries recursively request series, not every episode', () async {
    final api = RecordingLibraryService([page([movie('1')], 1)]);
    final container = setup(api);
    await container.read(librarySearchProvider(key).notifier).initBrowse(
      ViewModel.createEmpty('shows', CollectionType.tvshows),
    );
    expect(api.calls.single[#parentId], 'shows');
    expect(api.calls.single[#recursive], true);
    expect(api.calls.single[#includeItemTypes], [BaseItemKind.series]);
    expect(api.calls.single[#searchTerm], isNull);
  });

  test('visible sort choices change the Jellyfin query', () async {
    final api = RecordingLibraryService([page([movie('1')], 1)]);
    final container = setup(api);
    await container.read(librarySearchProvider(key).notifier).initBrowse(view, sort: LiteSort.newest);
    expect(api.calls.single[#sortBy], contains(ItemSortBy.datecreated));
    expect(api.calls.single[#sortOrder], [SortOrder.descending]);
    expect(api.calls.single[#parentId], 'movies');
  });

  test('Favorites lists every movie and show page, never episodes or seasons', () async {
    final api = RecordingLibraryService([
      page([movie('1'), movie('old-episode', kind: BaseItemKind.episode)], 4),
      page([movie('show', kind: BaseItemKind.series), movie('old-season', kind: BaseItemKind.season)], 4),
    ]);
    final container = setup(api);
    final provider = librarySearchProvider(key);
    await container.read(provider.notifier).initFavoriteBrowse();
    await container.read(provider.notifier).loadMore();

    expect(api.calls.map((request) => request[#startIndex]), [0, 2]);
    for (final request in api.calls) {
      expect(request[#includeItemTypes], [BaseItemKind.movie, BaseItemKind.series]);
      expect(request[#parentId], isNull);
      expect(request[#isFavorite], true);
      expect(request[#recursive], true);
      expect(request[#searchTerm], isNull);
    }
    expect(container.read(provider).posters.map((item) => item.id), ['1', 'show']);
    expect(container.read(provider).allDoneFetching, true);
    expect(liteEpisodeOrSeason(movie('episode', kind: BaseItemKind.episode)), true);
    expect(liteFavoriteEligible(movie('episode', kind: BaseItemKind.episode)), false);
  });

  test('layout and sort preferences are independent and persist across containers', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final container = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    expect(container.read(liteLayoutProvider('episodes')), LiteLayout.list);
    expect(container.read(liteLayoutProvider('library:movies')), LiteLayout.grid);
    container.read(liteLayoutProvider('library:movies').notifier).cycle();
    container.read(liteSortProvider('library:movies').notifier).cycle();
    expect(container.read(liteLayoutProvider('library:shows')), LiteLayout.grid);
    expect(container.read(liteSortProvider('favorites')), LiteSort.title);
    container.dispose();

    final reopened = ProviderContainer(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)]);
    addTearDown(reopened.dispose);
    expect(reopened.read(liteLayoutProvider('library:movies')), LiteLayout.compact);
    expect(reopened.read(liteSortProvider('library:movies')), LiteSort.newest);
    expect(LiteLayout.list.columns(680), 1);
    expect(LiteLayout.compact.columns(680), greaterThan(LiteLayout.grid.columns(680)));
  });

  testWidgets('first server library is focused before Android detects a controller', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          offlineStateProvider.overrideWithValue(false),
          sharedPreferencesProvider.overrideWithValue(prefs),
          viewsProvider.overrideWith((ref) => StartupViewsNotifier(ref)),
        ],
        child: MaterialApp(
          localizationsDelegates: FladderLocalizations.localizationsDelegates,
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          home: AdaptiveLayout(
            data: const AdaptiveLayoutModel(
              viewSize: ViewSize.phone,
              layoutMode: LayoutMode.single,
              inputDevice: InputDevice.touch,
              platform: TargetPlatform.android,
              isDesktop: false,
              posterDefaults: PosterDefaults(size: 250, ratio: 0.7),
              controller: {},
              sideBarWidth: 0, topBarHeight: 0, statusBarHeight: 0,
            ),
            child: const Scaffold(body: LibraryScreen()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final first = find.ancestor(of: find.text('First movies'), matching: find.byType(FocusButton));
    final second = find.ancestor(of: find.text('Second shows'), matching: find.byType(FocusButton));
    expect(tester.state<FocusButtonState>(first).focusNode.hasFocus, isTrue);
    expect(tester.state<FocusButtonState>(second).focusNode.hasFocus, isFalse);
    expect(find.byTooltip('Change view'), findsOneWidget);
    expect(find.byType(IconButton), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('the dedicated library page loads nested movies without a search box', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final api = NestedMovieLibraryService();
    final selected = view.copyWith(name: "Dada's movies");
    expect(LibraryBrowseRoute(selected).routeName, LibraryBrowseRoute.name);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          jellyApiProvider.overrideWithValue(api),
          sharedPreferencesProvider.overrideWithValue(prefs),
          for (final item in api.items)
            syncedItemProvider(item).overrideWith((ref) => Stream.value(null)),
        ],
        child: MaterialApp(
          localizationsDelegates: FladderLocalizations.localizationsDelegates,
          locale: const Locale('en'),
          supportedLocales: AppLocalizations.supportedLocales,
          home: AdaptiveLayout(
            data: const AdaptiveLayoutModel(
              viewSize: ViewSize.phone,
              layoutMode: LayoutMode.single,
              inputDevice: InputDevice.touch,
              platform: TargetPlatform.android,
              isDesktop: false,
              posterDefaults: PosterDefaults(size: 250, ratio: 0.7),
              controller: {},
              sideBarWidth: 0,
              topBarHeight: 0,
              statusBarHeight: 0,
            ),
            child: Scaffold(body: LibraryBrowseScreen(view: selected)),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("Dada's movies"), findsOneWidget);
    expect(find.text('Movie nested-1'), findsWidgets);
    expect(find.text('Movie nested-2'), findsWidgets);
    expect(find.byType(EditableText), findsNothing);
    expect(api.calls, hasLength(1));
    expect(api.calls.single[#searchTerm], isNull);
    await tester.tap(find.byKey(const ValueKey('layout-library:movies')));
    await tester.pumpAndSettle();
    expect(find.text('Compact'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('layout-library:movies')));
    await tester.pumpAndSettle();
    expect(find.text('List'), findsOneWidget);
    expect(find.text('Movie nested-1'), findsWidgets);
    expect(api.calls, hasLength(1));
  });
}
