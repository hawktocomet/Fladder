"""Guard the native menu's initial-state/lifecycle contract.

These checks protect the known source-level regressions; actual Compose input
and track switching still require an Android device.
"""
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[1] / "android/app/src/main/kotlin/nl/jknaapen/fladder"


class NativeTrackPickerTest(unittest.TestCase):
    def test_pickers_read_current_state_and_do_not_auto_close_empty_lists(self):
        for name, state in (("AudioSelection.kt", "exoAudioTracks"), ("SubtitlePicker.kt", "exoSubTracks")):
            with self.subTest(picker=name):
                text = (ROOT / "composables/dialogs" / name).read_text()
                self.assertIn("implementation.playbackData.collectAsState()", text)
                self.assertIn(f"{state}.collectAsState()", text)
                self.assertNotIn("collectAsState(emptyList())", text)
                self.assertNotIn("LaunchedEffect(Unit) { onDismissRequest() }", text)
                self.assertIn("TrackPickerEmpty(", text)

    def test_disabling_one_track_type_does_not_disable_a_renderer_by_type_number(self):
        code = (ROOT / "utility/TrackHelper.kt").read_text()
        for track_type in ("AUDIO", "TEXT"):
            self.assertNotIn(f"setRendererDisabled(C.TRACK_TYPE_{track_type}", code)
            self.assertIn(f"clearOverridesOfType(C.TRACK_TYPE_{track_type})", code)
            self.assertIn(f"setTrackTypeDisabled(C.TRACK_TYPE_{track_type}", code)

    def test_native_tracks_are_updated_at_each_tracks_changed_event(self):
        code = (ROOT / "player/ExoPlayer.kt").read_text()
        listener = code.split("override fun onTracksChanged", 1)[1].split("exoPlayer.addListener", 1)[0]
        self.assertIn("exoSubTracks.value = subTracks", listener)
        self.assertIn("exoAudioTracks.value = audioTracks", listener)
        self.assertNotIn("postDelayed", listener)
        self.assertIn("properlySetSubAndAudioTracks", listener)


if __name__ == "__main__":
    unittest.main()
