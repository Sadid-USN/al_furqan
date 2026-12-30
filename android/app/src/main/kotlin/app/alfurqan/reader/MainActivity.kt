package app.alfurqan.reader

import android.os.StatFs
import android.content.Context
import android.content.pm.PackageManager
import android.database.ContentObserver
import android.media.AudioManager
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.media.MediaRouter
import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.plugin.common.EventChannel
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : AudioServiceActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "al_furqan/haptics")
            .setMethodCallHandler(TouchFeedback(applicationContext))
        registerAudioOutput(flutterEngine, applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BLUETOOTH_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "configure") {
                    val enabled = call.arguments == true &&
                        (packageManager.hasSystemFeature(PackageManager.FEATURE_BLUETOOTH) ||
                            packageManager.hasSystemFeature(PackageManager.FEATURE_BLUETOOTH_LE))
                    val preferences = getSharedPreferences(BLUETOOTH_PREFS, MODE_PRIVATE)
                    val wasEnabled = preferences.getBoolean("enabled", false)
                    preferences.edit().putBoolean("enabled", enabled).apply()
                    if (enabled && !wasEnabled && android.os.Build.VERSION.SDK_INT >= 31 &&
                        checkSelfPermission(android.Manifest.permission.BLUETOOTH_CONNECT) !=
                            PackageManager.PERMISSION_GRANTED) {
                        requestPermissions(arrayOf(android.Manifest.permission.BLUETOOTH_CONNECT), 177)
                    }
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "al_furqan/storage")
            .setMethodCallHandler { call, result ->
                if (call.method != "capacity") {
                    result.notImplemented()
                } else {
                    val disk = StatFs(filesDir.absolutePath)
                    result.success(listOf(disk.availableBytes, disk.totalBytes))
                }
            }
    }
}

// Register once, including when a Bluetooth broadcast created the engine
// before the Android activity. Replacing an active EventChannel loses its sink.
internal fun registerAudioOutput(engine: FlutterEngine, context: android.content.Context) {
    if (!engine.plugins.has(MediaOutput::class.java)) {
        engine.plugins.add(MediaOutput(context.applicationContext))
    }
}

// Only the selected media route counts. A paired phone/headset may have
// call audio enabled while music is still routed to the loudspeaker.
private class MediaOutput(private val context: Context) :
    MediaRouter.SimpleCallback(), EventChannel.StreamHandler,
    io.flutter.embedding.engine.plugins.FlutterPlugin {
    private val router = context.getSystemService(MediaRouter::class.java)
    private val audio = context.getSystemService(AudioManager::class.java)
    private var channel: EventChannel? = null
    private var playback: MethodChannel? = null
    private var lastVolume = 0
    private val volume = object : ContentObserver(Handler(Looper.getMainLooper())) {
        override fun onChange(selfChange: Boolean) {
            val level = audio.getStreamVolume(AudioManager.STREAM_MUSIC)
            if (level == lastVolume) return
            lastVolume = level
            if (level > 0 && bluetooth() && audio.mode == AudioManager.MODE_NORMAL && !audio.isMusicActive) {
                playback?.invokeMethod("volumeChanged", null)
            }
        }
    }

    private fun bluetooth() =
        router.getSelectedRoute(type).deviceType == MediaRouter.RouteInfo.DEVICE_TYPE_BLUETOOTH

    override fun onAttachedToEngine(binding: io.flutter.embedding.engine.plugins.FlutterPlugin.FlutterPluginBinding) {
        playback = MethodChannel(binding.binaryMessenger, BLUETOOTH_CHANNEL)
        channel = EventChannel(binding.binaryMessenger, "al_furqan/output")
        channel?.setStreamHandler(this)
    }

    override fun onDetachedFromEngine(binding: io.flutter.embedding.engine.plugins.FlutterPlugin.FlutterPluginBinding) {
        onCancel(null)
        channel?.setStreamHandler(null)
        channel = null
        playback = null
    }

    private val type = MediaRouter.ROUTE_TYPE_LIVE_AUDIO
    private var sink: EventChannel.EventSink? = null

    private fun publish() {
        sink?.success(bluetooth())
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        lastVolume = audio.getStreamVolume(AudioManager.STREAM_MUSIC)
        context.contentResolver.registerContentObserver(Settings.System.CONTENT_URI, true, volume)
        sink = events
        router.addCallback(type, this)
        publish()
    }

    override fun onRouteSelected(router: MediaRouter, type: Int, info: MediaRouter.RouteInfo) = publish()
    override fun onRouteChanged(router: MediaRouter, info: MediaRouter.RouteInfo) = publish()

    override fun onCancel(arguments: Any?) {
        context.contentResolver.unregisterContentObserver(volume)
        router.removeCallback(this)
        sink = null
    }
}
