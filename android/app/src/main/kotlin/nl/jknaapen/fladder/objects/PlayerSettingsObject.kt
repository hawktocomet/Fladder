package nl.jknaapen.fladder.objects

import AutoNextType
import PlayerSettings
import PlayerSettingsPigeon
import Screensaver
import SubtitleSettings
import androidx.compose.ui.graphics.Color
import androidx.media3.ui.AspectRatioFrameLayout
import androidx.media3.common.util.UnstableApi
import androidx.annotation.OptIn
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.map
import kotlin.time.DurationUnit
import kotlin.time.toDuration

@OptIn(UnstableApi::class)
object PlayerSettingsObject : PlayerSettingsPigeon {
    val settings: MutableStateFlow<PlayerSettings?> = MutableStateFlow(null)
    val subtitleSettings: MutableStateFlow<SubtitleSettings?> = MutableStateFlow(null)
    val skipMap = settings.map { it?.skipTypes ?: mapOf() }

    val forwardSpeed =
        settings.map {
            (it?.skipForward ?: 1L).toDuration(DurationUnit.MILLISECONDS)
        }
    val backwardSpeed = settings.map {
        (it?.skipBackward ?: 1L).toDuration(
            DurationUnit.MILLISECONDS
        )
    }

    val themeColor = settings.map { settings ->
        settings?.themeColor.let {
            if (it == null) null else Color(it)
        }
    }

    val autoNextType = settings.map { settings ->
        settings?.autoNextType ?: AutoNextType.OFF
    }

    val acceptedOrientations = settings.map { settings ->
        settings?.acceptedOrientations ?: emptyList()
    }

    val fillScreen = settings.map { settings -> settings?.fillScreen ?: false }

    // The native renderer changes display scaling locally; this is not a
    // Jellyfin transcoding quality setting. Keep the user's choice for this app process.
    val videoFit = MutableStateFlow(AspectRatioFrameLayout.RESIZE_MODE_FIT)

    fun cycleVideoFit() {
        videoFit.value = when (videoFit.value) {
            AspectRatioFrameLayout.RESIZE_MODE_FIT -> AspectRatioFrameLayout.RESIZE_MODE_ZOOM
            AspectRatioFrameLayout.RESIZE_MODE_ZOOM -> AspectRatioFrameLayout.RESIZE_MODE_FILL
            else -> AspectRatioFrameLayout.RESIZE_MODE_FIT
        }
    }

    val screenSaver = settings.map { settings -> settings?.screensaver ?: Screensaver.LOGO }
    override fun sendPlayerSettings(playerSettings: PlayerSettings) {
        settings.value = playerSettings
    }
}