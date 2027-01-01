package nl.jknaapen.fladder.utility

import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.view.InputDevice
import android.view.KeyEvent
import android.view.MotionEvent
import kotlin.math.abs

/**
 * Normalize Android gamepads without turning the handset into an Android TV.
 * D-pad keys and touch are passed through; A/B use the platform's select/back semantics.
 * The left stick provides one directional key at a time with bounded hold repeats.
 */
class HandheldInput(private val dispatch: (KeyEvent) -> Boolean) {
    private val handler = Handler(Looper.getMainLooper())
    private var activeKey = KeyEvent.KEYCODE_UNKNOWN
    private var downTime = 0L
    private var deviceId = 0
    private var repeats = 0
    private val heldTriggerAxes = mutableMapOf<Pair<Int, Int>, Long>()
    private val lastDirectionDown = mutableMapOf<Pair<Int, Int>, Long>()

    /** Keep taps immediate, but do not let a hardware key-repeat burst outrun
     * the animation. Suppress repeated face buttons rather than toggling twice. */
    fun shouldConsumeRepeat(event: KeyEvent): Boolean {
        val identity = event.deviceId to event.keyCode
        if (event.action == KeyEvent.ACTION_UP) {
            lastDirectionDown.remove(identity)
            return false
        }
        if (event.action != KeyEvent.ACTION_DOWN) return false
        val directional = event.keyCode in setOf(
            KeyEvent.KEYCODE_DPAD_UP, KeyEvent.KEYCODE_DPAD_DOWN,
            KeyEvent.KEYCODE_DPAD_LEFT, KeyEvent.KEYCODE_DPAD_RIGHT
        )
        if (directional) {
            val last = lastDirectionDown[identity]
            val interval = if (last == event.downTime) 400L else 200L
            if (event.repeatCount > 0 && last != null && event.eventTime - last < interval) return true
            lastDirectionDown[identity] = event.eventTime
            return false
        }
        return event.repeatCount > 0 && event.keyCode in setOf(
            KeyEvent.KEYCODE_BUTTON_A, KeyEvent.KEYCODE_BUTTON_B,
            KeyEvent.KEYCODE_BUTTON_X, KeyEvent.KEYCODE_BUTTON_Y,
            KeyEvent.KEYCODE_BUTTON_START, KeyEvent.KEYCODE_DPAD_CENTER,
            KeyEvent.KEYCODE_BUTTON_L1, KeyEvent.KEYCODE_BUTTON_R1,
            KeyEvent.KEYCODE_BUTTON_L2, KeyEvent.KEYCODE_BUTTON_R2
        )
    }

    private val repeat = object : Runnable {
        override fun run() {
            if (activeKey == KeyEvent.KEYCODE_UNKNOWN) return
            send(KeyEvent.ACTION_DOWN, ++repeats)
            handler.postDelayed(this, 200)
        }
    }

    fun mapKey(event: KeyEvent, playback: Boolean = false): KeyEvent {
        val mapped = when (event.keyCode) {
            KeyEvent.KEYCODE_BUTTON_A -> KeyEvent.KEYCODE_DPAD_CENTER
            // Flutter must see B as a focus-aware key; Android BACK bypasses Flutter focus.
            KeyEvent.KEYCODE_BUTTON_B -> if (playback) KeyEvent.KEYCODE_BACK else KeyEvent.KEYCODE_ESCAPE
            KeyEvent.KEYCODE_BUTTON_START -> if (playback) KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE else event.keyCode
            else -> event.keyCode
        }
        if (mapped == event.keyCode) return event
        return KeyEvent(
            event.downTime, event.eventTime, event.action, mapped, event.repeatCount,
            event.metaState, event.deviceId, 0, event.flags, InputDevice.SOURCE_DPAD
        )
    }

    fun handleMotion(event: MotionEvent, playback: Boolean = false): Boolean {
        if (event.action != MotionEvent.ACTION_MOVE ||
            !event.isFromSource(InputDevice.SOURCE_JOYSTICK)) return false

        val triggerHandled = if (playback) {
            val left = handleTriggerAxis(event, KeyEvent.KEYCODE_BUTTON_L2,
                MotionEvent.AXIS_LTRIGGER, MotionEvent.AXIS_BRAKE)
            val right = handleTriggerAxis(event, KeyEvent.KEYCODE_BUTTON_R2,
                MotionEvent.AXIS_RTRIGGER, MotionEvent.AXIS_GAS)
            left || right
        } else false

        val x = event.getAxisValue(MotionEvent.AXIS_X)
        val y = event.getAxisValue(MotionEvent.AXIS_Y)
        // Hysteresis ensures stick noise cannot navigate or release a held key.
        val threshold = if (activeKey == KeyEvent.KEYCODE_UNKNOWN) 0.65f else 0.45f
        val next = when {
            abs(x) < threshold && abs(y) < threshold -> KeyEvent.KEYCODE_UNKNOWN
            activeKey == KeyEvent.KEYCODE_DPAD_RIGHT && x >= threshold && abs(y) < abs(x) + 0.2f -> activeKey
            activeKey == KeyEvent.KEYCODE_DPAD_LEFT && x <= -threshold && abs(y) < abs(x) + 0.2f -> activeKey
            activeKey == KeyEvent.KEYCODE_DPAD_DOWN && y >= threshold && abs(x) < abs(y) + 0.2f -> activeKey
            activeKey == KeyEvent.KEYCODE_DPAD_UP && y <= -threshold && abs(x) < abs(y) + 0.2f -> activeKey
            abs(x) > abs(y) -> if (x > 0) KeyEvent.KEYCODE_DPAD_RIGHT else KeyEvent.KEYCODE_DPAD_LEFT
            else -> if (y > 0) KeyEvent.KEYCODE_DPAD_DOWN else KeyEvent.KEYCODE_DPAD_UP
        }
        if (next != activeKey || event.deviceId != deviceId) {
            cancelStick()
            if (next != KeyEvent.KEYCODE_UNKNOWN) {
                deviceId = event.deviceId
                activeKey = next
                downTime = SystemClock.uptimeMillis()
                send(KeyEvent.ACTION_DOWN, 0)
                handler.postDelayed(repeat, 400)
            }
        }
        // Other axes remain available to the framework.
        return triggerHandled || next != KeyEvent.KEYCODE_UNKNOWN
    }

    // Some Android controllers expose triggers as motion axes rather than keys.
    // Prefer genuine keys on devices advertising them; otherwise synthesize one
    // key press per threshold crossing, with hysteresis and no hold repeats.
    private fun handleTriggerAxis(event: MotionEvent, key: Int, axis: Int, alternate: Int): Boolean {
        if (event.device?.hasKeys(key)?.firstOrNull() == true) return false
        val identity = event.deviceId to key
        val heldAt = heldTriggerAxes[identity]
        val value = maxOf(event.getAxisValue(axis), event.getAxisValue(alternate))
        if (heldAt == null && value >= 0.65f) {
            val now = SystemClock.uptimeMillis()
            heldTriggerAxes[identity] = now
            dispatch(KeyEvent(now, now, KeyEvent.ACTION_DOWN, key, 0,
                0, event.deviceId, 0, 0, InputDevice.SOURCE_GAMEPAD))
            return true
        }
        if (heldAt != null && value <= 0.35f) {
            heldTriggerAxes.remove(identity)
            dispatch(KeyEvent(heldAt, SystemClock.uptimeMillis(), KeyEvent.ACTION_UP, key, 0,
                0, event.deviceId, 0, 0, InputDevice.SOURCE_GAMEPAD))
            return true
        }
        return heldAt != null
    }

    fun cancel() {
        cancelStick()
        val now = SystemClock.uptimeMillis()
        heldTriggerAxes.forEach { (identity, heldAt) ->
            dispatch(KeyEvent(heldAt, now, KeyEvent.ACTION_UP, identity.second, 0,
                0, identity.first, 0, 0, InputDevice.SOURCE_GAMEPAD))
        }
        heldTriggerAxes.clear()
    }

    private fun cancelStick() {
        handler.removeCallbacks(repeat)
        if (activeKey != KeyEvent.KEYCODE_UNKNOWN) send(KeyEvent.ACTION_UP, 0)
        activeKey = KeyEvent.KEYCODE_UNKNOWN
        repeats = 0
    }

    private fun send(action: Int, repeatCount: Int) {
        dispatch(KeyEvent(
            downTime, SystemClock.uptimeMillis(), action, activeKey, repeatCount,
            0, deviceId, 0, 0, InputDevice.SOURCE_DPAD
        ))
    }
}
