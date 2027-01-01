import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:fladder/l10n/generated/app_localizations.dart';
import 'package:fladder/models/items/episode_model.dart';
import 'package:fladder/models/items/item_shared_models.dart';
import 'package:fladder/models/items/overview_model.dart';
import 'package:fladder/models/items/media_streams_model.dart';
import 'package:fladder/src/video_player_helper.g.dart' as native;
import 'package:fladder/wrappers/players/native_player.dart';

EpisodeModel episode(UserData data) => EpisodeModel(
  id: 'special',
  name: 'Special',
  seriesName: 'Test series',
  season: 0,
  episode: 1,
  episodeEnd: null,
  overview: const OverviewModel(),
  parentId: 'series',
  playlistId: null,
  images: null,
  childCount: null,
  primaryRatio: null,
  userData: data,
  parentImages: null,
  mediaStreams: MediaStreamsModel(versionStreams: []),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('episode label is driven by its saved position, not optional played percentage', () async {
    final l10n = await AppLocalizations.delegate.load(const Locale('en'));
    final saved = episode(const UserData(playbackPositionTicks: 600000000));
    expect(saved.userData.playBackPosition, const Duration(minutes: 1));
    expect(saved.userData.hasResumePosition, isTrue);
    expect(saved.playButtonLabel(l10n), startsWith('Resume'));
    final finished = episode(const UserData(progress: 100, played: true));
    expect(finished.userData.hasResumePosition, isFalse);
    expect(finished.playButtonLabel(l10n), startsWith('Play'));
  });

  test('unknown runtime does not mark a partially watched download complete', () {
    expect(UserData.isPlayed(const Duration(minutes: 3), Duration.zero), isFalse);
    expect(UserData.isPlayed(Duration.zero, Duration.zero), isNull);
    const runtime = Duration(minutes: 20);
    expect(UserData.isPlayed(const Duration(seconds: 30), runtime), isNull);
    expect(UserData.isPlayed(const Duration(minutes: 10), runtime), isFalse);
    expect(UserData.isPlayed(const Duration(minutes: 19), runtime), isTrue);
  });

  test('native playback state preserves real duration and ignores TIME_UNSET', () async {
    final player = NativePlayer();
    Future<void> update(int duration) => player.onPlaybackStateChanged(native.PlaybackState(
      position: 60000,
      buffered: 70000,
      duration: duration,
      playing: false,
      buffering: false,
      completed: false,
      failed: false,
    ));
    await update(1200000);
    expect(player.lastState.position, const Duration(minutes: 1));
    expect(player.lastState.duration, const Duration(minutes: 20));
    await update(-9223372036854775807);
    expect(player.lastState.duration, const Duration(minutes: 20));
  });
}
