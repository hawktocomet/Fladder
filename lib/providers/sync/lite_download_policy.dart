/// Expand the requested scope without downloading another season or episode.
/// A null season and episode means the entire series, not metadata only.
bool shouldQueueSeriesEpisode({
  required String? selectedEpisodeId,
  required String? selectedSeasonId,
  required String? episodeId,
  required String? seasonId,
  required bool? canDownload,
  required bool alreadyDownloaded,
}) {
  if (canDownload == false || alreadyDownloaded) return false;
  if (selectedEpisodeId != null) return selectedEpisodeId == episodeId;
  return selectedSeasonId == null || selectedSeasonId == seasonId;
}
