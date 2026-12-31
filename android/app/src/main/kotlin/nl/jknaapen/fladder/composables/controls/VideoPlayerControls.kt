package nl.jknaapen.fladder.composables.controls

import androidx.activity.compose.BackHandler
import androidx.activity.compose.LocalActivity
import androidx.annotation.OptIn
import androidx.compose.foundation.background
import androidx.compose.foundation.gestures.detectTapGestures
import androidx.compose.foundation.focusable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.RowScope
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.displayCutoutPadding
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeContentPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.wrapContentHeight
import androidx.compose.foundation.layout.wrapContentSize
import androidx.compose.foundation.layout.wrapContentWidth
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.MutableState
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.scale
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import android.view.KeyEvent
import androidx.compose.ui.input.key.onPreviewKeyEvent
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.media3.common.util.UnstableApi
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.ui.AspectRatioFrameLayout
import io.github.rabehx.iconsax.Iconsax
import io.github.rabehx.iconsax.filled.AudioSquare
import io.github.rabehx.iconsax.filled.Backward
import io.github.rabehx.iconsax.filled.Check
import io.github.rabehx.iconsax.filled.Flash
import io.github.rabehx.iconsax.filled.Forward
import io.github.rabehx.iconsax.filled.Pause
import io.github.rabehx.iconsax.filled.Play
import io.github.rabehx.iconsax.filled.SliderVertical
import io.github.rabehx.iconsax.filled.Subtitle
import io.github.rabehx.iconsax.outline.CloseSquare
import io.github.rabehx.iconsax.outline.Refresh
import kotlinx.coroutines.delay
import nl.jknaapen.fladder.composables.dialogs.AudioPicker
import nl.jknaapen.fladder.composables.dialogs.ChapterSelectionSheet
import nl.jknaapen.fladder.composables.dialogs.PlaybackSpeedPicker
import nl.jknaapen.fladder.composables.dialogs.SubtitlePicker
import nl.jknaapen.fladder.composables.shared.CurrentTime
import nl.jknaapen.fladder.objects.PlayerSettingsObject
import nl.jknaapen.fladder.objects.VideoPlayerObject
import nl.jknaapen.fladder.utility.ImmersiveSystemBars
import nl.jknaapen.fladder.utility.leanBackEnabled
import kotlin.time.Duration.Companion.seconds


@OptIn(UnstableApi::class)
@Composable
fun CustomVideoControls(
    exoPlayer: ExoPlayer,
) {
    var showControls by remember { mutableStateOf(false) }
    val lastInteraction = remember { mutableLongStateOf(System.currentTimeMillis()) }

    val showAudioDialog = remember { mutableStateOf(false) }
    val showSubDialog = remember { mutableStateOf(false) }
    var showChapterDialog by remember { mutableStateOf(false) }
    var showSpeedDialog by remember { mutableStateOf(false) }

    var showOptions by remember { mutableStateOf(false) }
    val dialogOpen = showAudioDialog.value || showSubDialog.value ||
        showChapterDialog || showSpeedDialog
    val isTVMode by VideoPlayerObject.implementation.isTVMode.collectAsState(false)
    val activity = LocalActivity.current
    val buffering by VideoPlayerObject.buffering.collectAsState(true)
    val playing by VideoPlayerObject.playing.collectAsState(false)
    val controlsPadding = 16.dp
    val videoFit by PlayerSettingsObject.videoFit.collectAsState()
    val aspectLabel = when (videoFit) {
        AspectRatioFrameLayout.RESIZE_MODE_ZOOM -> "Zoom"
        AspectRatioFrameLayout.RESIZE_MODE_FILL -> "Stretch"
        else -> "Fit"
    }

    ImmersiveSystemBars(isImmersive = !showControls)
    val playerFocus = remember { FocusRequester() }
    val bottomControlFocusRequester = remember { FocusRequester() }
    val optionsFocusRequester = remember { FocusRequester() }
    val hasSubtitles by VideoPlayerObject.hasSubtracks.collectAsState(false)
    val hasAudioTracks by VideoPlayerObject.hasAudioTracks.collectAsState(false)
    val chapters by VideoPlayerObject.chapters.collectAsState(emptyList())

    fun updateLastInteraction() {
        showControls = true
        lastInteraction.longValue = System.currentTimeMillis()
    }

    fun hideControls() {
        showOptions = false
        showControls = false
    }

    fun dismissOrBack() {
        when {
            showAudioDialog.value -> showAudioDialog.value = false
            showSubDialog.value -> showSubDialog.value = false
            showChapterDialog -> showChapterDialog = false
            showSpeedDialog -> showSpeedDialog = false
            showOptions -> { showOptions = false; updateLastInteraction() }
            showControls -> hideControls()
            else -> activity?.finish()
        }
    }

    BackHandler(enabled = true) { dismissOrBack() }

    // Only visible controls may receive focus. An idle player has a dedicated
    // focus target, so the first A press cannot activate an invisible button.
    LaunchedEffect(showControls, dialogOpen, showOptions) {
        if (!dialogOpen) {
            when {
                showControls && showOptions -> optionsFocusRequester.requestFocus()
                showControls -> bottomControlFocusRequester.requestFocus()
                else -> playerFocus.requestFocus()
            }
        }
    }

    LaunchedEffect(lastInteraction.longValue, showControls, playing, dialogOpen, showOptions) {
        if (showControls && playing && !dialogOpen && !showOptions) {
            delay(5.seconds)
            hideControls()
        }
    }

    var currentSkipTime by remember { mutableLongStateOf(0L) }
    val lastSeekInteraction = remember { mutableLongStateOf(0L) }
    LaunchedEffect(lastSeekInteraction.longValue) {
        delay(1.seconds)
        currentSkipTime = 0L
    }
    fun seek(delta: Long) {
        if (!exoPlayer.isCurrentMediaItemSeekable) return
        val end = exoPlayer.duration
        val target = (exoPlayer.currentPosition + delta).coerceAtLeast(0L)
        exoPlayer.seekTo(if (end >= 0) target.coerceAtMost(end) else target)
        currentSkipTime += delta
        lastSeekInteraction.longValue = System.currentTimeMillis()
    }

    // Consume both halves of the button that revealed the controls.
    var revealKey by remember { mutableStateOf(KeyEvent.KEYCODE_UNKNOWN) }

    Box(
        modifier = Modifier
            .fillMaxSize()
            .focusRequester(playerFocus)
            .onPreviewKeyEvent { composeEvent ->
                val event = composeEvent.nativeKeyEvent
                val code = event.keyCode
                val down = event.action == KeyEvent.ACTION_DOWN
                if (code == revealKey && revealKey != KeyEvent.KEYCODE_UNKNOWN) {
                    if (event.action == KeyEvent.ACTION_UP) revealKey = KeyEvent.KEYCODE_UNKNOWN
                    return@onPreviewKeyEvent true
                }
                if (dialogOpen) return@onPreviewKeyEvent false
                when (code) {
                    KeyEvent.KEYCODE_MEDIA_STOP -> {
                        if (down && event.repeatCount == 0) activity?.finish()
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_MEDIA_PLAY -> {
                        if (down) exoPlayer.play()
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_MEDIA_PAUSE -> {
                        if (down) { exoPlayer.pause(); updateLastInteraction() }
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, KeyEvent.KEYCODE_BUTTON_START -> {
                        if (down && event.repeatCount == 0) {
                            if (exoPlayer.playWhenReady) exoPlayer.pause() else exoPlayer.play()
                            updateLastInteraction()
                        }
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_BUTTON_X -> {
                        if (down && event.repeatCount == 0) {
                            PlayerSettingsObject.cycleVideoFit()
                            updateLastInteraction()
                        }
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_BUTTON_Y -> {
                        if (down && event.repeatCount == 0) {
                            updateLastInteraction()
                            showOptions = !showOptions
                        }
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_BUTTON_L1, KeyEvent.KEYCODE_BUTTON_R1 -> {
                        if (down && !isTVMode) {
                            seek(if (code == KeyEvent.KEYCODE_BUTTON_L1) -10000L else 10000L)
                            if (showControls) updateLastInteraction()
                        }
                        return@onPreviewKeyEvent true
                    }
                    KeyEvent.KEYCODE_BACK, KeyEvent.KEYCODE_ESCAPE, KeyEvent.KEYCODE_BUTTON_B -> {
                        if (event.action == KeyEvent.ACTION_UP) dismissOrBack()
                        return@onPreviewKeyEvent true
                    }
                }
                if (!showControls) {
                    when (code) {
                        KeyEvent.KEYCODE_DPAD_LEFT, KeyEvent.KEYCODE_DPAD_RIGHT -> {
                            if (down && !isTVMode) seek(if (code == KeyEvent.KEYCODE_DPAD_LEFT) -10000L else 10000L)
                            return@onPreviewKeyEvent true
                        }
                        KeyEvent.KEYCODE_DPAD_UP, KeyEvent.KEYCODE_DPAD_DOWN,
                        KeyEvent.KEYCODE_DPAD_CENTER, KeyEvent.KEYCODE_ENTER,
                        KeyEvent.KEYCODE_BUTTON_A, KeyEvent.KEYCODE_SPACE -> {
                            if (down) {
                                revealKey = code
                                updateLastInteraction()
                            }
                            return@onPreviewKeyEvent true
                        }
                    }
                } else if (down) {
                    lastInteraction.longValue = System.currentTimeMillis()
                }
                false
            }
            .focusable()
            .pointerInput(Unit) {
                detectTapGestures {
                    if (showControls) hideControls() else updateLastInteraction()
                }
            },
        contentAlignment = Alignment.BottomCenter
    ) {
        if (showControls) Box {
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalArrangement = Arrangement.SpaceBetween,
                modifier = Modifier
                    .fillMaxWidth()
            ) {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .wrapContentHeight()
                        .background(
                            brush = Brush.linearGradient(
                                colors = listOf(
                                    Color.Black.copy(alpha = 0.90f),
                                    Color.Black.copy(alpha = 0f),
                                ),
                                start = Offset(0f, 0f),
                                end = Offset(0f, Float.POSITIVE_INFINITY)
                            ),
                        )
                        .safeContentPadding(),
                    horizontalArrangement = Arrangement.spacedBy(12.dp, alignment = Alignment.Start)
                ) {
                    Column(
                        modifier = Modifier
                            .padding(controlsPadding)
                            .weight(1f),
                    ) {
                        Row(
                            horizontalArrangement = Arrangement.SpaceBetween,
                            verticalAlignment = Alignment.CenterVertically,
                        ) {
                            val state by VideoPlayerObject.implementation.playbackData.collectAsState(
                                null
                            )
                            state?.let {
                                ItemHeader(
                                    modifier = Modifier
                                        .weight(1f),
                                    it
                                )
                            }
                            if (!leanBackEnabled(LocalContext.current)) {
                                IconButton(
                                    {
                                        activity?.finish()
                                    }
                                ) {
                                    Icon(
                                        Iconsax.Outline.CloseSquare,
                                        modifier = Modifier
                                            .size(42.dp)
                                            .focusable(false),
                                        contentDescription = "Close icon",
                                        tint = Color.White,
                                    )
                                }
                            } else {
                                CurrentTime()
                            }
                        }
                    }
                }
                Spacer(modifier = Modifier.weight(1f))
                // Progress Bar
                Column(
                    modifier = Modifier
                        .background(
                            brush = Brush.linearGradient(
                                colors = listOf(
                                    Color.Black.copy(alpha = 0f),
                                    Color.Black.copy(alpha = 0.9f),
                                ),
                                start = Offset(0f, 0f),
                                end = Offset(0f, Float.POSITIVE_INFINITY)
                            ),
                        )
                        .padding(horizontal = controlsPadding)
                        .displayCutoutPadding()
                        .padding(top = 8.dp, bottom = controlsPadding)
                ) {
                    Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
                        verticalAlignment = Alignment.CenterVertically,
                    ) {
                        CustomButton(onClick = {
                            PlayerSettingsObject.cycleVideoFit()
                            updateLastInteraction()
                        }) { Text("Aspect: $aspectLabel") }
                        CustomButton(onClick = {
                            showOptions = !showOptions
                            updateLastInteraction()
                        }) { Text("Options") }
                    }
                    if (showOptions) Row(
                        modifier = Modifier.fillMaxWidth(),
                        horizontalArrangement = Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally),
                    ) {
                        CustomButton(
                            modifier = Modifier.focusRequester(optionsFocusRequester),
                            onClick = { showSpeedDialog = true },
                        ) { Text("Speed") }
                        CustomButton(enabled = hasAudioTracks, onClick = { showAudioDialog.value = true }) { Text("Audio") }
                        CustomButton(enabled = hasSubtitles, onClick = { showSubDialog.value = true }) { Text("Subtitles") }
                        CustomButton(enabled = chapters?.isNotEmpty() == true, onClick = { showChapterDialog = true }) { Text("Chapters") }
                    }
                    ProgressBar(
                        modifier = Modifier,
                        exoPlayer, bottomControlFocusRequester, ::updateLastInteraction
                    )
                    Row(
                        horizontalArrangement = Arrangement.Center,
                        verticalAlignment = Alignment.CenterVertically,
                        modifier = Modifier
                            .fillMaxWidth()
                    ) {
                        PlaybackButtons(exoPlayer, bottomControlFocusRequester) {
                            updateLastInteraction()
                        }
                        if (isTVMode) RightButtons(showAudioDialog, showSubDialog)
                    }
                }
            }
        }
        SegmentSkipOverlay()
        SeekOverlay(value = currentSkipTime)
        if (buffering && !playing) {
            CircularProgressIndicator(
                modifier = Modifier
                    .align(alignment = Alignment.Center)
                    .size(64.dp),
                strokeCap = StrokeCap.Round,
                strokeWidth = 10.dp
            )
        }
    }

    if (showAudioDialog.value) {
        AudioPicker(
            player = exoPlayer,
            onDismissRequest = {
                showAudioDialog.value = false
            }
        )
    }

    if (showSubDialog.value) {
        SubtitlePicker(
            player = exoPlayer,
            onDismissRequest = {
                showSubDialog.value = false
            }
        )
    }

    if (showChapterDialog) {
        ChapterSelectionSheet(
            onSelected = {
                exoPlayer.seekTo(it.time)
                showChapterDialog = false
            },
            onDismiss = {
                showChapterDialog = false
            }
        )
    }

    if (showSpeedDialog) {
        PlaybackSpeedPicker(
            player = exoPlayer,
            onDismissRequest = {
                showSpeedDialog = false
            }
        )
    }
}

// Control Buttons
@Composable
fun PlaybackButtons(
    player: ExoPlayer,
    bottomControlFocusRequester: FocusRequester,
    onPause: () -> Unit,
) {
    val state by VideoPlayerObject.videoPlayerState.collectAsState(null)

    val forwardSpeed = 10.seconds
    val backwardSpeed = 10.seconds

    val playbackData by VideoPlayerObject.implementation.playbackData.collectAsState(null)
    val nextVideo = playbackData?.nextVideo
    val previousVideo = playbackData?.previousVideo

    val isPlaying = state?.playing ?: false

    val isTVMode by VideoPlayerObject.implementation.isTVMode.collectAsState(false)

    Row(
        modifier = Modifier
            .padding(horizontal = 4.dp, vertical = 6.dp)
            .wrapContentWidth(),
        horizontalArrangement = Arrangement.spacedBy(
            12.dp,
            alignment = Alignment.CenterHorizontally
        ),
        verticalAlignment = Alignment.CenterVertically,
    ) {
        if (!isTVMode) {
            CustomButton(
                onClick = { VideoPlayerObject.videoPlayerControls?.loadPreviousVideo {} },
                enabled = previousVideo != null,
            ) {
                Icon(
                    Iconsax.Filled.Backward,
                    contentDescription = previousVideo?.title,
                )
            }
            CustomButton(
                onClick = {
                    player.seekTo(
                        player.currentPosition - backwardSpeed.inWholeMilliseconds
                    )
                },
            ) {
                Box(
                    modifier = Modifier
                        .wrapContentSize(),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        Iconsax.Outline.Refresh,
                        modifier = Modifier.size(42.dp),
                        contentDescription = "Backwards",
                    )
                    Text(
                        "-${backwardSpeed.inWholeSeconds}",
                        style = MaterialTheme.typography.bodySmall
                    )
                }
            }
        }
        CustomButton(
            modifier = Modifier
                .focusRequester(bottomControlFocusRequester),
            enableScaledFocus = true,
            onClick = {
                if (player.isPlaying) {
                    player.pause()
                    onPause()
                } else {
                    player.play()
                }
            },
        ) {
            Icon(
                if (isPlaying) Iconsax.Filled.Pause else Iconsax.Filled.Play,
                modifier = Modifier.size(45.dp),
                contentDescription = if (isPlaying) "Pause" else "Play",
            )
        }
        if (!isTVMode) {
            CustomButton(
                onClick = {
                    player.seekTo(
                        player.currentPosition + forwardSpeed.inWholeMilliseconds
                    )
                },
            ) {
                Box(
                    modifier = Modifier
                        .wrapContentSize(),
                    contentAlignment = Alignment.Center,
                ) {
                    Icon(
                        Iconsax.Outline.Refresh,
                        contentDescription = "Forward",
                        modifier = Modifier
                            .size(42.dp)
                            .scale(scaleX = -1f, scaleY = 1f),
                    )
                    Text(
                        forwardSpeed.inWholeSeconds.toString(),
                        style = MaterialTheme.typography.bodySmall
                    )
                }
            }

            CustomButton(
                onClick = { VideoPlayerObject.videoPlayerControls?.loadNextVideo {} },
                enabled = nextVideo != null,
            ) {
                Icon(
                    Iconsax.Filled.Forward,
                    contentDescription = nextVideo?.title,
                )
            }
        }
    }
}

@Composable
internal fun RowScope.LeftButtons(
    openChapterSelection: () -> Unit,
    openPlaybackSpeedPicker: () -> Unit,
) {
    val chapters by VideoPlayerObject.chapters.collectAsState(emptyList())
    val isTVMode by VideoPlayerObject.implementation.isTVMode.collectAsState(false)


    Row(
        modifier = Modifier.weight(1f),
        horizontalArrangement = Arrangement.spacedBy(12.dp, alignment = Alignment.Start)
    ) {
        if (!isTVMode) {
            CustomButton(
                onClick = openChapterSelection,
                enabled = chapters?.isNotEmpty() == true
            ) {
                Icon(
                    Iconsax.Filled.Check,
                    contentDescription = "Show chapters",
                )
            }

            CustomButton(
                onClick = openPlaybackSpeedPicker,
                enabled = true
            ) {
                Icon(
                    Iconsax.Filled.Flash,
                    contentDescription = "Playback Speed",
                )
            }
        }
    }
}

@Composable
internal fun RowScope.RightButtons(
    showAudioDialog: MutableState<Boolean>,
    showSubDialog: MutableState<Boolean>
) {
    val hasSubtitles by VideoPlayerObject.hasSubtracks.collectAsState(false)
    val hasAudioTracks by VideoPlayerObject.hasAudioTracks.collectAsState(false)

    val isTVMode by VideoPlayerObject.implementation.isTVMode.collectAsState(false)

    Row(
        modifier = Modifier.weight(1f),
        horizontalArrangement = Arrangement.spacedBy(12.dp, alignment = Alignment.End)
    ) {
        if (isTVMode) {
            CustomButton(
                onClick = {
                    VideoPlayerObject.toggleGuideVisibility()
                },
            ) {
                Icon(
                    Iconsax.Filled.SliderVertical,
                    contentDescription = "TV Guide",
                )
            }
        } else {
            CustomButton(
                enabled = hasAudioTracks,
                onClick = {
                    showAudioDialog.value = true
                },
            ) {
                Icon(
                    Iconsax.Filled.AudioSquare,
                    contentDescription = "Audio Track",
                )
            }
            CustomButton(
                enabled = hasSubtitles,
                onClick = {
                    showSubDialog.value = true
                },
            ) {
                Icon(
                    Iconsax.Filled.Subtitle,
                    contentDescription = "Subtitles",
                )
            }
        }
    }
}
