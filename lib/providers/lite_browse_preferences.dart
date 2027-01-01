import 'dart:async';
import 'package:collection/collection.dart';

import 'package:flutter_riverpod/legacy.dart';

import 'package:fladder/models/item_base_model.dart';
import 'package:fladder/models/library_search/library_search_options.dart';
import 'package:fladder/providers/shared_provider.dart';

enum LiteLayout {
  grid('Grid'),
  compact('Compact'),
  list('List');

  const LiteLayout(this.label);
  final String label;
  int columns(double width, {double tileWidth = 150}) =>
      this == list ? 1 : (width / (this == compact ? tileWidth * 0.7 : tileWidth)).floor().clamp(1, 10).toInt();
}

enum LiteSort {
  title('A–Z', SortingOptions.sortName, SortingOrder.ascending),
  newest('Newest', SortingOptions.dateAdded, SortingOrder.descending),
  year('Year', SortingOptions.releaseDate, SortingOrder.descending);

  const LiteSort(this.label, this.option, this.order);
  final String label;
  final SortingOptions option;
  final SortingOrder order;

  int compare(ItemBaseModel a, ItemBaseModel b) {
    final result = switch (this) {
      title => 0,
      newest => (b.overview.dateAdded ?? DateTime(0)).compareTo(a.overview.dateAdded ?? DateTime(0)),
      year => (b.overview.yearAired ?? 0).compareTo(a.overview.yearAired ?? 0),
    };
    if (result != 0) return result;
    final titleResult = a.title.toLowerCase().compareTo(b.title.toLowerCase());
    return titleResult != 0 ? titleResult : a.id.compareTo(b.id);
  }
}

/// Separate preferences for collections, individual libraries, favorites,
/// offline media, seasons and episode lists. No new settings categories.
final liteLayoutProvider = StateNotifierProvider.family<LiteLayoutPreference, LiteLayout, String>((ref, scope) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final key = 'lite.layout.$scope';
  final stored = prefs.getString(key);
  final fallback = scope == 'episodes' ? LiteLayout.list : LiteLayout.grid;
  final initial = LiteLayout.values.where((value) => value.name == stored).firstOrNull ?? fallback;
  return LiteLayoutPreference(initial, (value) => prefs.setString(key, value.name));
});

class LiteLayoutPreference extends StateNotifier<LiteLayout> {
  LiteLayoutPreference(LiteLayout initial, this.persist) : super(initial);
  final Future<bool> Function(LiteLayout) persist;

  void cycle({List<LiteLayout> choices = LiteLayout.values}) {
    final index = choices.indexOf(state);
    state = choices[(index + 1) % choices.length];
    unawaited(persist(state).then<void>((_) {}));
  }
}

final liteSortProvider = StateNotifierProvider.family<LiteSortPreference, LiteSort, String>((ref, scope) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final key = 'lite.sort.$scope';
  final stored = prefs.getString(key);
  final initial = LiteSort.values.where((value) => value.name == stored).firstOrNull ?? LiteSort.title;
  return LiteSortPreference(initial, (value) => prefs.setString(key, value.name));
});

class LiteSortPreference extends StateNotifier<LiteSort> {
  LiteSortPreference(LiteSort initial, this.persist) : super(initial);
  final Future<bool> Function(LiteSort) persist;

  LiteSort cycle() {
    state = LiteSort.values[(state.index + 1) % LiteSort.values.length];
    unawaited(persist(state).then<void>((_) {}));
    return state;
  }
}
