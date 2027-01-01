import 'package:flutter_test/flutter_test.dart';

import 'package:fladder/models/playback/lite_playback_policy.dart';
import 'package:fladder/providers/sync/lite_download_policy.dart';

void main() {
  test('series, season and episode download scopes queue only their missing allowed leaves', () {
    bool selected({String? episode, String? season, String? target = 'e1', String? parent = 's1',
      bool? allowed = true, bool downloaded = false}) => shouldQueueSeriesEpisode(
      selectedEpisodeId: episode, selectedSeasonId: season, episodeId: target, seasonId: parent,
      canDownload: allowed, alreadyDownloaded: downloaded,
    );
    expect(selected(), isTrue);
    expect(selected(parent: 's2'), isTrue);
    expect(selected(season: 's1'), isTrue);
    expect(selected(season: 's2'), isFalse);
    expect(selected(episode: 'e1'), isTrue);
    expect(selected(episode: 'e2'), isFalse);
    expect(selected(downloaded: true), isFalse);
    expect(selected(allowed: false), isFalse);
  });

  test('automatic playback chooses direct, transcode or local without prompting', () async {
    final calls = <String>[];
    Future<String?> choose({bool reachable = true, String? stream, String? transcode, String? local}) =>
        selectLitePlayback<String>(
          serverReachable: reachable,
          direct: () async { calls.add('direct'); return stream; },
          transcode: () async { calls.add('transcode'); return transcode; },
          offline: () async { calls.add('offline'); return local; },
        );
    expect(await choose(stream: 'remote', local: 'file'), 'remote');
    expect(calls, ['direct']);
    calls.clear();
    expect(await choose(transcode: 'transcoded', local: 'file'), 'transcoded');
    expect(calls, ['direct', 'transcode']);
    calls.clear();
    expect(await choose(reachable: false, stream: 'remote', local: 'file'), 'file');
    expect(calls, ['offline']);
    calls.clear();
    expect(await choose(local: 'file'), 'file');
    expect(calls, ['direct', 'transcode', 'offline']);
    calls.clear();
    expect(await choose(reachable: false), isNull);
    expect(calls, ['offline']);
  });
}
