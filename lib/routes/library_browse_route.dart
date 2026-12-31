import 'package:flutter/foundation.dart';

import 'package:auto_route/auto_route.dart';

import 'package:fladder/jellyfin/jellyfin_open_api.enums.swagger.dart';
import 'package:fladder/models/view_model.dart';
import 'package:fladder/screens/library/library_browse_screen.dart';

/// An explicit browse route, independent from the global search page. Carry
/// the selected library with the route instead of re-discovering it in a
/// cache that may have changed during navigation.
class LibraryBrowseRoute extends PageRouteInfo<ViewModel> {
  LibraryBrowseRoute(ViewModel view)
      : super(
          name,
          args: view,
          rawPathParams: {'libraryId': view.id},
          rawQueryParams: {'name': view.name, 'type': view.collectionType.name},
        );

  static const String name = 'LibraryBrowseRoute';

  static final PageInfo page = PageInfo(
    name,
    builder: (data) {
      final view = data.argsAs<ViewModel>(
        orElse: () {
          final kind = CollectionType.values.firstWhere(
            (type) => type.name == data.queryParams.optString('type'),
            orElse: () => CollectionType.folders,
          );
          return ViewModel.createEmpty(data.pathParams.getString('libraryId'), kind)
              .copyWith(name: data.queryParams.optString('name') ?? '');
        },
      );
      return LibraryBrowseScreen(view: view, key: ValueKey(view.id));
    },
  );
}
