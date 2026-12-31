import 'package:chopper/chopper.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'package:fladder/jellyfin/jellyfin_open_api.enums.swagger.dart';
import 'package:fladder/models/item_base_model.dart';
import 'package:fladder/models/items/item_shared_models.dart';
import 'package:fladder/models/items/overview_model.dart';
import 'package:fladder/models/view_model.dart';
import 'package:fladder/models/library_search/library_search_model.dart';
import 'package:fladder/providers/api_provider.dart';
import 'package:fladder/providers/library_search_provider.dart';
import 'package:fladder/providers/service_provider.dart';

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

ItemBaseModel movie(String id) => ItemBaseModel(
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
  jellyType: BaseItemKind.movie,
);

Response<ServerQueryResult> page(List<ItemBaseModel> items, int total) =>
    Response(http.Response('', 200), ServerQueryResult(items: items, totalRecordCount: total));

void main() {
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

  test('opening a real library immediately returns its unfiltered children', () async {
    final api = RecordingLibraryService([page([movie('1'), movie('2')], 2)]);
    final container = setup(api);
    final provider = librarySearchProvider(key);
    final notifier = container.read(provider.notifier);
    await notifier.initBrowse(view);
    final state = container.read(provider);

    expect(api.calls, hasLength(1));
    final request = api.calls.single;
    expect(request[#parentId], 'movies');
    expect(request[#recursive], false);
    expect(request[#searchTerm], isNull);
    expect(request[#includeItemTypes], isNull);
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

  test('an empty successful library stops pagination', () async {
    final api = RecordingLibraryService([page([], 0)]);
    final container = setup(api);
    final provider = librarySearchProvider(key);
    final notifier = container.read(provider.notifier);
    await notifier.initBrowse(view);
    await notifier.loadMore();

    expect(notifier.browseFailed, false);
    expect(container.read(provider).allDoneFetching, true);
    expect(api.calls, hasLength(1));
  });
}
