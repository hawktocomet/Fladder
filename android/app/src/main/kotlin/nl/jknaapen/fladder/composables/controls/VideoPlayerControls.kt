package nl.jknaapen.fladder.composables.controls

import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.SystemClock
import android.text.format.DateFormat
import java.util.Date
import android.view.KeyEvent
import androidx.activity.compose.BackHandler
import androidx.activity.compose.LocalActivity
import androidx.annotation.OptIn
import androidx.compose.foundation.background
import androidx.compose.foundation.focusable
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeContentPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.widthIn
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.input.key.onPreviewKeyEvent
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.AspectRatioFrameLayout
import io.github.rabehx.iconsax.Iconsax
import io.github.rabehx.iconsax.filled.Pause
import io.github.rabehx.iconsax.filled.Play
import kotlinx.coroutines.delay
import nl.jknaapen.fladder.composables.dialogs.AudioPicker
import nl.jknaapen.fladder.composables.dialogs.SubtitlePicker
import nl.jknaapen.fladder.composables.dialogs.TrackButton
import nl.jknaapen.fladder.objects.PlayerSettingsObject
import nl.jknaapen.fladder.objects.VideoPlayerObject
import nl.jknaapen.fladder.utility.ImmersiveSystemBars
import nl.jknaapen.fladder.utility.capitalize

private enum class PlayerMenu { AUDIO, SUBTITLES, ASPECT }

@OptIn(UnstableApi::class)
@Composable
fun CustomVideoControls(exoPlayer: ExoPlayer) {
    var showControls by remember { mutableStateOf(false) }
    var menu by remember { mutableStateOf<PlayerMenu?>(null) }
    var lastInteraction by remember { mutableLongStateOf(SystemClock.elapsedRealtime()) }
    var returnFocus by remember { mutableStateOf<FocusRequester?>(null) }
    val activity = LocalActivity.current
    val playerFocus = remember { FocusRequester() }
    val playFocus = remember { FocusRequester() }
    val audioFocus = remember { FocusRequester() }
    val subtitleFocus = remember { FocusRequester() }
    val aspectFocus = remember { FocusRequester() }

    val playbackData by VideoPlayerObject.implementation.playbackData.collectAsState(null)
    val isTVMode by VideoPlayerObject.implementation.isTVMode.collectAsState(false)
    val buffering by VideoPlayerObject.buffering.collectAsState(true)
    val playing by VideoPlayerObject.playing.collectAsState(false)
    val hasAudioTracks by VideoPlayerObject.hasAudioTracks.collectAsState(false)
    val hasSubtitles by VideoPlayerObject.hasSubtracks.collectAsState(false)
    val videoFit by PlayerSettingsObject.videoFit.collectAsState()
    val hasPrevious = !isTVMode && playbackData?.previousVideo != null
    val hasNext = !isTVMode && playbackData?.nextVideo != null

    ImmersiveSystemBars(isImmersive = !showControls)

    fun interact() {
        showControls = true
        lastInteraction = SystemClock.elapsedRealtime()
    }

    fun closeMenu() {
        menu = null
        interact()
    }

    fun hideControls() {
        menu = null
        returnFocus = null
        showControls = false
    }

    fun dismissOrBack() {
        when {
            menu != null -> closeMenu()
            showControls -> hideControls()
            else -> activity?.finish()
        }
    }

    fun openMenu(value: PlayerMenu, focus: FocusRequester) {
        returnFocus = focus
        menu = value
        interact()
    }

    BackHandler(enabled = true) { dismissOrBack() }

    // There are no hidden transport focus targets. A menu replaces the bottom
    // controls until it closes, so directional input cannot escape into them.
    LaunchedEffect(showControls, menu) {
        if (menu == null) {
            if (showControls) {
                val target = when (returnFocus) {
                    audioFocus -> if (hasAudioTracks) audioFocus else playFocus
                    subtitleFocus -> if (hasSubtitles) subtitleFocus else playFocus
                    aspectFocus -> aspectFocus
                    else -> playFocus
                }
                target.requestFocus()
                returnFocus = null
            } else {
                playerFocus.requestFocus()
            }
        }
    }

    LaunchedEffect(lastInteraction, showControls, playing, menu) {
        if (showControls && playing && menu == null) {
            delay(5000)
            hideControls()
        }
    }

    var currentSkipTime by remember { mutableLongStateOf(0L) }
    var lastSeekInteraction by remember { mutableLongStateOf(0L) }
    LaunchedEffect(lastSeekInteraction) {
        delay(1000)
        currentSkipTime = 0L
    }

    fun seek(delta: Long) {
        if (isTVMode || !exoPlayer.isCurrentMediaItemSeekable) return
        val end = exoPlayer.duration
        val target = (exoPlayer.currentPosition + delta).coerceAtLeast(0L)
        exoPlayer.seekTo(if (end >= 0) target.coerceAtMost(end) else target)
        currentSkipTime += delta
        lastSeekInteraction = SystemClock.elapsedRealtime()
        if (showControls) interact()
    }

    fun togglePlayback() {
        if (exoPlayer.playWhenReady) exoPlayer.pause() else exoPlayer.play()
        // Start is deliberately independent of overlay visibility.
        if (showControls) interact()
    }

    // The bridge uses the existing Jellyfin/offline playback queue. Do not send
    // another transition while the old item is still loading its replacement.
    var episodeRequestPending by remember { mutableStateOf(false) }
    var lastEpisodeRequest by remember { mutableLongStateOf(-1000L) }
    LaunchedEffect(playbackData?.currentItem?.id) { episodeRequestPending = false }
    LaunchedEffect(episodeRequestPending) {
        if (episodeRequestPending) {
            delay(3000)
            episodeRequestPending = false
        }
    }

    fun changeEpisode(previous: Boolean) {
        val now = SystemClock.elapsedRealtime()
        if (isTVMode || buffering || episodeRequestPending || now - lastEpisodeRequest < 800L) return
        if (previous && !hasPrevious || !previous && !hasNext) return
        val controls = VideoPlayerObject.videoPlayerControls ?: return
        episodeRequestPending = true
        lastEpisodeRequest = now
        val callback: (Result<Unit>) -> Unit = { if (it.isFailure) episodeRequestPending = false }
        if (previous) controls.loadPreviousVideo(callback) else controls.loadNextVideo(callback)
        if (showControls) interact()
    }

    // Consume both halves of the press that revealed the overlay.
    var revealKey by remember { mutableStateOf(KeyEvent.KEYCODE_UNKNOWN) }

    BoxWithConstraints(
        modifier = Modifier
            .fillMaxSize()
            .focusRequester(playerFocus)
            .onPreviewKeyEvent { composeEvent ->
                val event = composeEvent.nativeKeyEvent
                val code = event.keyCode
                val down = event.action == KeyEvent.ACTION_DOWN
                val firstDown = down && event.repeatCount == 0
                if (code == revealKey && revealKey != KeyEvent.KEYCODE_UNKNOWN) {
                    if (event.action == KeyEvent.ACTION_UP) revealKey = KeyEvent.KEYCODE_UNKNOWN
                    return@onPreviewKeyEvent true
                }
                when (code) {
                    KeyEvent.KEYCODE_BACK, KeyEvent.KEYCODE_ESCAPE, KeyEvent.KEYCODE_BUTTON_B -> {
                        if (event.action == KeyEvent.ACTION_UP) dismissOrBack()
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_MEDIA_STOP -> {
                        if (firstDown) activity?.finish()
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_MEDIA_PLAY -> {
                        if (firstDown) exoPlayer.play()
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_MEDIA_PAUSE -> {
                        if (firstDown) exoPlayer.pause()
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, KeyEvent.KEYCODE_BUTTON_START -> {
                        if (firstDown) togglePlayback()
                        return@onPreviewKeyEvent true
                    }
                    // No alternate options or aspect shortcuts in playback.
                    KeyEvent.KEYCODE_BUTTON_X, KeyEvent.KEYCODE_BUTTON_Y -> return@onPreviewKeyEvent true
                    KeyEvent.KEYCODE_BUTTON_L1, KeyEvent.KEYCODE_BUTTON_R1 -> {
                        if (firstDown && menu == null) seek(if (code == KeyEvent.KEYCODE_BUTTON_L1) -10000L else 10000L)
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_BUTTON_L2, KeyEvent.KEYCODE_BUTTON_R2 -> {
                        if (firstDown && menu == null) changeEpisode(code == KeyEvent.KEYCODE_BUTTON_L2)
                        return@onPreviewKeyEvent true
                    }
                }
                if (!showControls) {
                    when (code) {
                        KeyEvent.KEYCODE_DPAD_LEFT, KeyEvent.KEYCODE_DPAD_RIGHT -> {
                            if (down) seek(if (code == KeyEvent.KEYCODE_DPAD_LEFT) -10000L else 10000L)
                            return@onPreviewKeyEvent true
                        }
                        KeyEvent.KEYCODE_DPAD_UP, KeyEvent.KEYCODE_DPAD_DOWN,
                        KeyEvent.KEYCODE_DPAD_CENTER, KeyEvent.KEYCODE_ENTER,
                        KeyEvent.KEYCODE_BUTTON_A, KeyEvent.KEYCODE_SPACE -> {
                            if (firstDown) {
                                revealKey = code
                                interact()
                            }
                            return@onPreviewKeyEvent true
                        }
                    }
                } else if (down) {
                    lastInteraction = SystemClock.elapsedRealtime()
                }
                false
            }
            .focusable()
            .pointerInput(Unit) {
                detectTapGestures {
                    when {
                        menu != null -> closeMenu()
                        showControls -> hideControls()
                        else -> interact()
                    }
                }
            }
    ) {
        val compact = maxWidth < 560.dp
        val panelHeight = maxHeight * 0.65f
        if (showControls) {
            Column(Modifier.fillMaxSize()) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .background(Brush.verticalGradient(listOf(Color.Black.copy(alpha = 0.92f), Color.Transparent)))
                        .safeContentPadding()
                        .padding(horizontal = 16.dp, vertical = 8.dp),
                    horizontalArrangement = Arrangement.spacedBy(12.dp),
                    verticalAlignment = Alignment.CenterVertically,
                ) {
                    Column(Modifier.weight(1f)) {
                        playbackData?.currentItem?.let { item ->
                            Text(item.title, color = Color.White, style = MaterialTheme.typography.titleLarge,
                                maxLines = 1, overflow = TextOverflow.Ellipsis)
                            item.subTitle?.takeIf { it.isNotBlank() }?.let {
                                Text(it, color = Color.White, style = MaterialTheme.typography.bodyMedium,
                                    maxLines = 1, overflow = TextOverflow.Ellipsis)
                            }
                        }
                        playbackData?.mediaInfo?.let { info ->
                            val details = listOf(info.playbackType.name.capitalize, info.videoInformation)
                                .filter { it.isNotBlank() }.joinToString(" · ")
                            Text(details, color = Color.White.copy(alpha = 0.8f),
                                style = MaterialTheme.typography.labelSmall, maxLines = 1, overflow = TextOverflow.Ellipsis)
                        }
                    }
                    if (menu == null) {
                        PlayerDeviceStatus()
                        CustomButton(onClick = { activity?.finish() }, padding = 8.dp,
                            shape = RoundedCornerShape(8.dp)) { Text("Close") }
                    }
                }
                Spacer(Modifier.weight(1f))
                if (menu == null) {
                    Column(
                        Modifier
                            .fillMaxWidth()
                            .background(Brush.verticalGradient(listOf(Color.Transparent, Color.Black.copy(alpha = 0.94f))))
                            .safeContentPadding()
                            .padding(horizontal = 12.dp, vertical = 8.dp),
                        verticalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        ProgressBar(player = exoPlayer, bottomControlFocusRequester = playFocus,
                            onUserInteraction = ::interact)
                        val transport: @Composable () -> Unit = {
                            Row(horizontalArrangement = Arrangement.spacedBy(6.dp),
                                verticalAlignment = Alignment.CenterVertically) {
                                if (!isTVMode) PlayerTextButton("-10s", onClick = { seek(-10000L) })
                                CustomButton(modifier = Modifier.focusRequester(playFocus),
                                    onClick = ::togglePlayback, padding = 9.dp) {
                                    Icon(if (playing) Iconsax.Filled.Pause else Iconsax.Filled.Play,
                                        contentDescription = if (playing) "Pause" else "Play",
                                        modifier = Modifier.size(28.dp))
                                }
                                if (!isTVMode) PlayerTextButton("+10s", onClick = { seek(10000L) })
                            }
                        }
                        val options: @Composable () -> Unit = {
                            Row(horizontalArrangement = Arrangement.spacedBy(6.dp),
                                verticalAlignment = Alignment.CenterVertically) {
                                if (isTVMode) PlayerTextButton("Guide", onClick = { VideoPlayerObject.toggleGuideVisibility() })
                                PlayerTextButton("Audio", Modifier.focusRequester(audioFocus), hasAudioTracks) {
                                    openMenu(PlayerMenu.AUDIO, audioFocus)
                                }
                                PlayerTextButton("Subtitles", Modifier.focusRequester(subtitleFocus), hasSubtitles) {
                                    openMenu(PlayerMenu.SUBTITLES, subtitleFocus)
                                }
                                PlayerTextButton("Aspect", Modifier.focusRequester(aspectFocus)) {
                                    openMenu(PlayerMenu.ASPECT, aspectFocus)
                                }
                            }
                        }
                        if (compact || isTVMode) {
                            Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.CenterStart) { transport() }
                            Box(Modifier.fillMaxWidth(), contentAlignment = Alignment.CenterEnd) { options() }
                        } else {
                            Row(Modifier.fillMaxWidth(), verticalAlignment = Alignment.CenterVertically) {
                                transport()
                                Spacer(Modifier.weight(1f))
                                options()
                            }
                        }
                        val hints = buildList {
                            add("A Select")
                            add("B Hide")
                            add("START Play/Pause")
                            if (!isTVMode) add("L1/R1 Seek")
                            if (hasPrevious) add("L2 Previous")
                            if (hasNext) add("R2 Next")
                        }.joinToString("    ")
                        Text(hints, color = Color.White.copy(alpha = 0.85f),
                            style = MaterialTheme.typography.labelSmall,
                            modifier = Modifier.align(Alignment.CenterHorizontally))
                    }
                } else {
                    // Keep the menu in the activity's focus/input tree. A separate
                    // system dialog would bypass its gamepad mapping.
                    Column(
                        modifier = Modifier
                            .align(Alignment.End)
                            .safeContentPadding()
                            .padding(12.dp)
                            .widthIn(max = 320.dp)
                            .heightIn(max = panelHeight)
                            .background(Color.Black.copy(alpha = 0.94f), RoundedCornerShape(12.dp))
                            .padding(8.dp),
                        verticalArrangement = Arrangement.spacedBy(4.dp),
                    ) {
                        Text(when (menu) {
                            PlayerMenu.AUDIO -> "Audio"
                            PlayerMenu.SUBTITLES -> "Subtitles"
                            else -> "Aspect ratio"
                        }, color = Color.White, style = MaterialTheme.typography.titleMedium,
                            modifier = Modifier.padding(horizontal = 12.dp))
                        Box(Modifier.weight(1f, fill = false)) {
                            when (menu) {
                                PlayerMenu.AUDIO -> AudioPicker(exoPlayer, ::closeMenu)
                                PlayerMenu.SUBTITLES -> SubtitlePicker(exoPlayer, ::closeMenu)
                                PlayerMenu.ASPECT -> AspectPicker(videoFit, ::closeMenu)
                                null -> Unit
                            }
                        }
                        Text("A Select    B Back", color = Color.White.copy(alpha = 0.8f),
                            style = MaterialTheme.typography.labelSmall, modifier = Modifier.padding(horizontal = 12.dp))
                    }
                }
            }
        }
        SegmentSkipOverlay(showPrompt = menu == null)
        if (menu == null) SeekOverlay(value = currentSkipTime)
        if (buffering && !playing) {
            CircularProgressIndicator(Modifier.align(Alignment.Center).size(48.dp),
                strokeCap = StrokeCap.Round, strokeWidth = 6.dp)
        }
    }
}

@Composable
private fun PlayerTextButton(
    label: String,
    modifier: Modifier = Modifier,
    enabled: Boolean = true,
    onClick: () -> Unit,
) {
    CustomButton(modifier = modifier, onClick = onClick, enabled = enabled,
        padding = 9.dp, shape = RoundedCornerShape(8.dp)) {
        Text(label, style = MaterialTheme.typography.labelLarge, maxLines = 1)
    }
}

@OptIn(UnstableApi::class)
@Composable
private fun AspectPicker(selected: Int, onDismiss: () -> Unit) {
    val modes = listOf(
        AspectRatioFrameLayout.RESIZE_MODE_FIT to "Fit (original)",
        AspectRatioFrameLayout.RESIZE_MODE_ZOOM to "Zoom (crop)",
        AspectRatioFrameLayout.RESIZE_MODE_FILL to "Stretch",
    )
    val selectedFocus = remember { FocusRequester() }
    val selectedMode = if (modes.any { it.first == selected }) selected else modes.first().first
    val listState = rememberLazyListState(initialFirstVisibleItemIndex = modes.indexOfFirst { it.first == selectedMode })
    LaunchedEffect(selectedMode) {
        listState.scrollToItem(modes.indexOfFirst { it.first == selectedMode })
        withFrameNanos { }
        selectedFocus.requestFocus()
    }
    LazyColumn(state = listState) {
        modes.forEach { (mode, label) ->
            item { TrackButton(
                modifier = Modifier.fillMaxWidth().then(if (mode == selectedMode) Modifier.focusRequester(selectedFocus) else Modifier),
                selected = mode == selectedMode,
                onClick = {
                    PlayerSettingsObject.videoFit.value = mode
                    onDismiss()
                },
            ) { Text(label) } }
        }
    }
}


// This composable only exists while the regular controls are visible, and
// deliberately contains no clickable/focusable modifiers.
@Composable
private fun PlayerDeviceStatus() {
    val context = LocalContext.current
    var clock by remember { mutableStateOf(DateFormat.getTimeFormat(context).format(Date())) }
    var battery by remember { mutableStateOf<String?>(null) }
    LaunchedEffect(context) {
        while (true) {
            clock = DateFormat.getTimeFormat(context).format(Date())
            val status = runCatching {
                context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
            }.getOrNull()
            val level = status?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
            val scale = status?.getIntExtra(BatteryManager.EXTRA_SCALE, -1) ?: -1
            val charging = status?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0
            battery = if (level >= 0 && scale > 0) {
                val percentage = (level * 100 / scale).coerceIn(0, 100)
                if (charging != 0) "$percentage% ⚡" else "$percentage%"
            } else null
            delay(5_000)
        }
    }
    Column(horizontalAlignment = Alignment.End) {
        Text(clock, color = Color.White, style = MaterialTheme.typography.labelMedium, maxLines = 1)
        battery?.let {
            Text(it, color = Color.White.copy(alpha = 0.85f), style = MaterialTheme.typography.labelSmall, maxLines = 1)
        }
    }
}
