package app.alfurqan.reader

import android.bluetooth.BluetoothA2dp
import android.bluetooth.BluetoothLeAudio
import android.bluetooth.BluetoothProfile
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import com.ryanheise.audioservice.AudioServicePlugin
import io.flutter.plugin.common.MethodChannel

internal const val BLUETOOTH_CHANNEL = "al_furqan/bluetooth_playback"
internal const val BLUETOOTH_PREFS = "bluetooth_playback"

class BluetoothPlaybackReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != BluetoothA2dp.ACTION_CONNECTION_STATE_CHANGED &&
            !(Build.VERSION.SDK_INT >= 33 && intent.action == BluetoothLeAudio.ACTION_LE_AUDIO_CONNECTION_STATE_CHANGED)) return
        if (intent.getIntExtra(BluetoothProfile.EXTRA_STATE, -1) != BluetoothProfile.STATE_CONNECTED) return
        if (!context.getSharedPreferences(BLUETOOTH_PREFS, Context.MODE_PRIVATE)
                .getBoolean("enabled", false)) return

        val engine = AudioServicePlugin.getFlutterEngine(context.applicationContext)
        registerAudioOutput(engine, context.applicationContext)
        val receiver = goAsync()
        val handler = Handler(Looper.getMainLooper())
        var pending = true
        val finish = Runnable { if (pending) { pending = false; receiver.finish() } }
        handler.postDelayed(finish, 8500)
        MethodChannel(engine.dartExecutor.binaryMessenger, BLUETOOTH_CHANNEL)
            .invokeMethod("resume", null, object : MethodChannel.Result {
                private fun done() {
                    if (pending) {
                        handler.removeCallbacks(finish)
                        finish.run()
                    }
                }
                override fun success(result: Any?) = done()
                override fun error(code: String, message: String?, details: Any?) = done()
                override fun notImplemented() = done()
            })
    }
}
