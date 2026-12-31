import 'dart:async';

import 'package:chopper/chopper.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import 'package:fladder/jellyfin/jellyfin_open_api.swagger.dart';
import 'package:fladder/l10n/generated/app_localizations.dart';
import 'package:fladder/localization_delegates.dart';
import 'package:fladder/models/account_model.dart';
import 'package:fladder/models/credentials_model.dart';
import 'package:fladder/models/items/movie_model.dart';
import 'package:fladder/models/syncing/sync_item.dart';
import 'package:fladder/providers/api_provider.dart';
import 'package:fladder/providers/service_provider.dart';
import 'package:fladder/providers/sync/sync_provider_helpers.dart';
import 'package:fladder/providers/user_provider.dart';
import 'package:fladder/screens/syncing/widgets/offline_download_button.dart';

AccountModel account() => AccountModel(
      name: 'Viewer',
      id: 'viewer',
      avatar: '',
      lastUsed: DateTime(2026),
      credentials: CredentialsModel(serverId: 'server', token: 'test'),
    );

class TestUser extends User {
  @override
  AccountModel? build() => account();
}

class AccountService implements JellyService {
  AccountService(this.allowed);

  final bool? allowed;
  final calls = <Symbol>[];

  @override
  Future<Response<UserDto>> usersMeGet() async {
    calls.add(#usersMeGet);
    return Response(
      http.Response('', 200),
      UserDto(
        id: 'viewer',
        policy: UserPolicy(
          authenticationProviderId: '',
          passwordResetProviderId: '',
          enableContentDownloading: allowed,
        ),
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) {
    throw StateError('Unexpected account endpoint: ${invocation.memberName}');
  }
}

void main() {
  for (final allowed in [true, false, null]) {
    test('library initializes download permission ($allowed) without dashboard/admin calls', () async {
      final api = AccountService(allowed);
      final container = ProviderContainer(overrides: [
        userProvider.overrideWith(TestUser.new),
        jellyApiProvider.overrideWithValue(api),
      ]);
      addTearDown(container.dispose);
      expect(container.read(userProvider)?.policy, isNull);
      expect(await container.read(userProvider.notifier).refreshLibraryAccount(), allowed);
      expect(container.read(userProvider)?.canDownload, allowed == true);
      expect(api.calls, [#usersMeGet]);
    });
  }

  testWidgets('movie Download button is visible even before account policy or sync lookup finishes', (tester) async {
    final movie = MovieModel.fromBaseDto(
      const BaseItemDto(id: 'movie', name: 'Movie', type: BaseItemKind.movie),
      null,
    );
    final stream = StreamController<SyncedItem?>();
    addTearDown(stream.close);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          userProvider.overrideWith(TestUser.new),
          syncedItemProvider(movie).overrideWith((ref) => stream.stream),
        ],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: FladderLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: OfflineDownloadButton(item: movie)),
        ),
      ),
    );
    await tester.pump();
    expect(find.byWidgetPredicate((widget) => widget is FilledButton), findsOneWidget);
    expect(find.text('Download movie'), findsOneWidget);
    stream.add(null);
    await tester.pump();
    expect(find.text('Download movie'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
