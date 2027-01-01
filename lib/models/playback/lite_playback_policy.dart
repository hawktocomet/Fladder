/// Online playback has priority; use downloaded media only when the server
/// cannot provide playback. Explicitly forced sources (e.g. live TV) keep
/// their existing negotiation rules.
Future<T?> selectLitePlayback<T>({
  required bool serverReachable,
  required Future<T?> Function() direct,
  required Future<T?> Function() transcode,
  required Future<T?> Function() offline,
  bool allowTranscodeRetry = true,
}) async {
  if (!serverReachable) return offline();
  final streamed = await direct();
  if (streamed != null) return streamed;
  if (allowTranscodeRetry) {
    final fallback = await transcode();
    if (fallback != null) return fallback;
  }
  return offline();
}
