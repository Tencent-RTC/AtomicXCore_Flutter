package io.trtc.liveexample.atomic_api_example

import android.app.UiModeManager
import android.media.*
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity(), EventChannel.StreamHandler {
    private val audio by lazy { getSystemService(AudioManager::class.java) }
    private val ui = Handler(Looper.getMainLooper())
    private var sink: EventChannel.EventSink? = null
    private var contrast = false
    private var removeContrast: (() -> Unit)? = null
    private var interrupted = false
    private var focused = false
    private val focusListener = AudioManager.OnAudioFocusChangeListener { focus ->
        if (focused) {
            interrupted = focus < 0
            publish()
        }
    }
    private val request by lazy {
        if (Build.VERSION.SDK_INT >= 26) AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
            .setAudioAttributes(AudioAttributes.Builder().setUsage(AudioAttributes.USAGE_MEDIA).build())
            .setOnAudioFocusChangeListener(focusListener, ui).build() else null
    }
    private val callback = object : AudioDeviceCallback() {
        override fun onAudioDevicesAdded(added: Array<out AudioDeviceInfo>) = publish()
        override fun onAudioDevicesRemoved(removed: Array<out AudioDeviceInfo>) = publish(removed.any(::headset))
    }

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        val messenger = engine.dartExecutor.binaryMessenger
        EventChannel(messenger, "live.example/events").setStreamHandler(this)
        MethodChannel(messenger, "live.example/media").setMethodCallHandler { call, result ->
            val enable = call.arguments == true
            when (call.method) {
                "screen" -> keepAwake(enable)
                "focus" -> audioFocus(enable)
                else -> return@setMethodCallHandler result.notImplemented()
            }
            result.success(null)
        }
    }

    private fun keepAwake(enabled: Boolean) {
        val flag = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
        if (enabled) window.addFlags(flag) else window.clearFlags(flag)
    }

    private fun headset(info: AudioDeviceInfo) = info.isSink && info.type in listOf(
        AudioDeviceInfo.TYPE_WIRED_HEADPHONES, AudioDeviceInfo.TYPE_WIRED_HEADSET,
        AudioDeviceInfo.TYPE_BLUETOOTH_A2DP, AudioDeviceInfo.TYPE_BLUETOOTH_SCO,
        AudioDeviceInfo.TYPE_USB_HEADSET, AudioDeviceInfo.TYPE_BLE_HEADSET
    )

    private fun publish(removed: Boolean = false) {
        sink?.success(mapOf(
            "headphones" to audio.getDevices(AudioManager.GET_DEVICES_OUTPUTS).any(::headset),
            "removed" to removed, "solid" to contrast, "interrupted" to interrupted
        ))
    }

    @Suppress("DEPRECATION")
    private fun audioFocus(enabled: Boolean) {
        if (focused == enabled) return
        focused = enabled
        if (enabled) {
            if (Build.VERSION.SDK_INT >= 26) audio.requestAudioFocus(request!!)
            else audio.requestAudioFocus(focusListener, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
        } else {
            if (Build.VERSION.SDK_INT >= 26) audio.abandonAudioFocusRequest(request!!)
            else audio.abandonAudioFocus(focusListener)
            interrupted = false
            publish()
        }
    }

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        sink = events
        audio.registerAudioDeviceCallback(callback, ui)
        if (Build.VERSION.SDK_INT >= 34) {
            val manager = getSystemService(UiModeManager::class.java)
            val listener = UiModeManager.ContrastChangeListener { contrast = it > 0f; publish() }
            manager.addContrastChangeListener(mainExecutor, listener)
            removeContrast = { manager.removeContrastChangeListener(listener) }
            contrast = manager.contrast > 0f
        }
        publish()
    }

    override fun onCancel(arguments: Any?) {
        sink = null
        audio.unregisterAudioDeviceCallback(callback)
        removeContrast?.invoke()
        removeContrast = null
        audioFocus(false)
        keepAwake(false)
    }

    override fun onDestroy() {
        if (sink != null) onCancel(null)
        super.onDestroy()
    }
}
