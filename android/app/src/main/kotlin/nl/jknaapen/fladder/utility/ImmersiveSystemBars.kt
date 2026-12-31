package nl.jknaapen.fladder.utility

import android.app.Activity
import android.content.Context
import android.content.ContextWrapper
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.ui.platform.LocalView
import nl.jknaapen.fladder.VideoPlayerActivity

private fun Context.findActivity(): Activity? = when (this) {
    is Activity -> this
    is ContextWrapper -> baseContext.takeUnless { it === this }?.findActivity()
    else -> null
}

@Composable
fun ImmersiveSystemBars(isImmersive: Boolean) {
    val view = LocalView.current

    DisposableEffect(view, isImmersive) {
        val activity = view.context.findActivity()
        val bars = if (activity is VideoPlayerActivity) {
            activity.handheldSystemBars
        } else {
            activity?.window?.let { HandheldSystemBars(it) }
        }
        bars?.setNavigationHidden(isImmersive)

        onDispose {
            // Restore navigation for a visible player overlay, but never the top bar.
            bars?.setNavigationHidden(false)
        }
    }
}
