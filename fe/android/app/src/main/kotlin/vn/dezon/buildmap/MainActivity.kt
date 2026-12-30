package vn.dezon.buildmap

import android.Manifest
import android.content.pm.PackageManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val voice by lazy { VoiceRecorder(this) }
    private var pendingStart: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, VOICE_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "start" -> startVoice(result)
                    "stop" -> voice.stop(result)
                    "cancel" -> {
                        voice.cancel()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, JPEG_CHANNEL)
            .setMethodCallHandler(JpegEncoder::handle)
    }

    private fun startVoice(result: MethodChannel.Result) {
        if (checkSelfPermission(Manifest.permission.RECORD_AUDIO) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            voice.start(result)
            return
        }
        pendingStart?.error("cancelled", null, null)
        pendingStart = result
        requestPermissions(arrayOf(Manifest.permission.RECORD_AUDIO), MIC_REQUEST)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != MIC_REQUEST) return
        val result = pendingStart ?: return
        pendingStart = null
        if (grantResults.firstOrNull() == PackageManager.PERMISSION_GRANTED) {
            voice.start(result)
        } else {
            result.error("denied", null, null)
        }
    }

    override fun onDestroy() {
        voice.cancel()
        super.onDestroy()
    }

    private companion object {
        const val VOICE_CHANNEL = "vn.dezon.buildmap/voice"
        const val JPEG_CHANNEL = "vn.dezon.buildmap/jpeg"
        const val MIC_REQUEST = 7301
    }
}
