package nl.jknaapen.fladder.utility

import android.view.Window
import androidx.core.view.WindowCompat
import androidx.core.view.WindowInsetsCompat
import androidx.core.view.WindowInsetsControllerCompat

/** Hide the status bar without hiding the user's normal Android navigation.
 * Media viewers may temporarily hide the navigation bar too. Android can
 * still reveal either transiently by swiping from the appropriate edge. */
class HandheldSystemBars(private val window: Window) {
    var navigationHidden: Boolean = false
        private set

    fun setNavigationHidden(hidden: Boolean) {
        navigationHidden = hidden
        apply()
    }

    fun apply() {
        WindowCompat.setDecorFitsSystemWindows(window, false)
        val controller = WindowCompat.getInsetsController(window, window.decorView)
        controller.systemBarsBehavior =
            WindowInsetsControllerCompat.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        if (navigationHidden) {
            controller.hide(WindowInsetsCompat.Type.navigationBars())
        } else {
            controller.show(WindowInsetsCompat.Type.navigationBars())
        }
        controller.hide(WindowInsetsCompat.Type.statusBars())
    }
}
