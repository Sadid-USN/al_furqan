package app.alfurqan.reader

import android.content.Context
import android.media.AudioAttributes
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/** One touch effect per accepted action. Never use notification or alarm vibration. */
internal class TouchFeedback(private val context: Context) : MethodChannel.MethodCallHandler {
    @Suppress("DEPRECATION")
    private val vibrator: Vibrator? by lazy {
        if (Build.VERSION.SDK_INT >= 31) {
            context.getSystemService(VibratorManager::class.java)?.defaultVibrator
        } else {
            context.getSystemService(Vibrator::class.java)
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "click") {
            result.notImplemented()
            return
        }
        try {
            click()
            result.success(null)
        } catch (_: SecurityException) {
            result.error("vibration_denied", null, null)
        }
    }

    @Suppress("DEPRECATION")
    private fun click() {
        val motor = vibrator ?: return
        if (!motor.hasVibrator()) return
        // Android 13+ applies the user's touch intensity through USAGE_TOUCH.
        if (Build.VERSION.SDK_INT < 33 && Settings.System.getInt(
                context.contentResolver, Settings.System.HAPTIC_FEEDBACK_ENABLED, 1
            ) == 0) return

        val attributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()
        if (Build.VERSION.SDK_INT < 26) {
            motor.vibrate(CLICK_MS, attributes)
            return
        }

        // Android supplies the fallback for a predefined click even without
        // hardware support for the optimized effect.
        val effect = if (Build.VERSION.SDK_INT >= 29) {
            VibrationEffect.createPredefined(VibrationEffect.EFFECT_HEAVY_CLICK)
        } else {
            VibrationEffect.createOneShot(CLICK_MS, VibrationEffect.DEFAULT_AMPLITUDE)
        }
        if (Build.VERSION.SDK_INT >= 33) {
            motor.vibrate(effect, VibrationAttributes.createForUsage(VibrationAttributes.USAGE_TOUCH))
        } else {
            motor.vibrate(effect, attributes)
        }
    }

    private companion object {
        const val CLICK_MS = 22L
    }
}
