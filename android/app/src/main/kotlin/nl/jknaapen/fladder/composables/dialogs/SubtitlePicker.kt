package nl.jknaapen.fladder.composables.dialogs

import androidx.annotation.OptIn
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.remember
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.unit.dp
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import nl.jknaapen.fladder.objects.Localized
import nl.jknaapen.fladder.objects.Translate
import nl.jknaapen.fladder.objects.VideoPlayerObject
import nl.jknaapen.fladder.utility.clearSubtitleTrack
import nl.jknaapen.fladder.utility.setInternalSubtitleTrack

@OptIn(UnstableApi::class)
@Composable
fun SubtitlePicker(
    player: ExoPlayer,
    onDismissRequest: () -> Unit,
) {
    val selectedIndex by VideoPlayerObject.currentSubtitleTrackIndex.collectAsState()
    val playbackData by VideoPlayerObject.implementation.playbackData.collectAsState()
    val subTitles = playbackData?.subtitleTracks.orEmpty().filter { it.index >= 0L }
    val internalSubTracks by VideoPlayerObject.exoSubTracks.collectAsState()

    if (internalSubTracks.isEmpty()) {
        TrackPickerEmpty("No subtitle tracks available", onDismissRequest)
        return
    }

    // External configurations follow streams embedded in the media source.
    val orderedSubTitles = subTitles.filterNot { it.external } +
        subTitles.filter { it.external && !it.url.isNullOrEmpty() }
    val offFocus = remember { FocusRequester() }
    val focusRequesters = remember(internalSubTracks) {
        internalSubTracks.associateWith { FocusRequester() }
    }

    val listState = rememberLazyListState()

    LaunchedEffect(selectedIndex, orderedSubTitles, internalSubTracks) {
        val index = orderedSubTitles.indexOfFirst { it.index == selectedIndex.toLong() }
        if (index !in internalSubTracks.indices) {
            listState.scrollToItem(0)
            withFrameNanos { }
            runCatching { offFocus.requestFocus() }
        } else {
            listState.scrollToItem(index + 1)
            withFrameNanos { }
            runCatching { focusRequesters[internalSubTracks[index]]?.requestFocus() }
        }
    }

    LazyColumn(
        state = listState,
        modifier = Modifier
            .fillMaxWidth()
            .padding(vertical = 2.dp),
    ) {
        item {
            TrackButton(
                modifier = Modifier.fillMaxWidth().focusRequester(offFocus),
                selected = selectedIndex == -1,
                onClick = {
                    VideoPlayerObject.setSubtitleTrackIndex(-1)
                    player.clearSubtitleTrack()
                    onDismissRequest()
                }
            ) {
                Translate(Localized::off) { Text(it) }
            }
        }
        internalSubTracks.forEachIndexed { index, track ->
            val serverSub = orderedSubTitles.elementAtOrNull(index)
            item {
                TrackButton(
                    modifier = Modifier.fillMaxWidth().focusRequester(focusRequesters[track]!!),
                    selected = serverSub?.index == selectedIndex.toLong(),
                    onClick = {
                        serverSub?.let { VideoPlayerObject.setSubtitleTrackIndex(it.index.toInt()) }
                        player.setInternalSubtitleTrack(track)
                        onDismissRequest()
                    },
                ) {
                    Text(serverSub?.name ?: track.label)
                }
            }
        }
    }
}
