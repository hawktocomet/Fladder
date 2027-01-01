package nl.jknaapen.fladder.composables.dialogs

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.defaultMinSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Icon
import androidx.compose.material3.Text
import androidx.compose.material3.LocalTextStyle
import androidx.compose.material3.MaterialTheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.remember
import androidx.compose.runtime.withFrameNanos
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.focus.FocusRequester
import androidx.compose.ui.focus.focusRequester
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import io.github.rabehx.iconsax.Iconsax
import io.github.rabehx.iconsax.filled.TickSquare
import nl.jknaapen.fladder.composables.controls.CustomButton

@Composable
internal fun TrackButton(
    modifier: Modifier = Modifier,
    onClick: () -> Unit,
    selected: Boolean = false,
    content: @Composable () -> Unit,
) {
    val textStyle =
        MaterialTheme.typography.bodyMedium.copy(fontWeight = FontWeight.Bold)

    CustomButton(
        backgroundColor = Color.White.copy(alpha = 0.25f),
        modifier = modifier
            .padding(vertical = 6.dp, horizontal = 12.dp)
            .defaultMinSize(minHeight = 40.dp),
        onClick = onClick,
    ) {
        Row(
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            verticalAlignment = Alignment.CenterVertically,
        ) {
            if (selected) {
                Icon(
                    imageVector = Iconsax.Filled.TickSquare,
                    contentDescription = "",
                )
            }
            CompositionLocalProvider(LocalTextStyle provides textStyle) {
                content()
            }
        }
    }
}

/** Track discovery can lag by a frame or while buffering. Do not auto-dismiss
 * a picker when it has no rows yet; give the user an explicit Back action. */
@Composable
internal fun TrackPickerEmpty(message: String, onBack: () -> Unit) {
    val focus = remember { FocusRequester() }
    LaunchedEffect(Unit) {
        withFrameNanos { }
        runCatching { focus.requestFocus() }
    }
    Column(Modifier.fillMaxWidth().padding(4.dp)) {
        Text(message, color = Color.White, modifier = Modifier.padding(horizontal = 12.dp))
        TrackButton(Modifier.fillMaxWidth().focusRequester(focus), onClick = onBack) {
            Text("Back")
        }
    }
}
