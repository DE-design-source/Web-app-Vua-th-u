package vn.dezon.buildmap

import android.content.Context
import android.media.MediaRecorder
import android.os.Build
import io.flutter.plugin.common.MethodChannel
import java.io.File

/** Ghi âm ghi chú thẩm định ra AAC (ADTS) trong bộ nhớ đệm, trả về byte khi dừng. */
class VoiceRecorder(private val context: Context) {
    private var recorder: MediaRecorder? = null
    private var file: File? = null

    fun start(result: MethodChannel.Result) {
        cancel()
        val out = File(context.cacheDir, "voice_note.aac")
        @Suppress("DEPRECATION")
        val r = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            MediaRecorder(context)
        } else {
            MediaRecorder()
        }
        try {
            r.setAudioSource(MediaRecorder.AudioSource.MIC)
            r.setOutputFormat(MediaRecorder.OutputFormat.AAC_ADTS)
            r.setAudioEncoder(MediaRecorder.AudioEncoder.AAC)
            r.setAudioChannels(1)
            r.setAudioSamplingRate(16000)
            r.setAudioEncodingBitRate(32000)
            r.setOutputFile(out.absolutePath)
            r.prepare()
            r.start()
        } catch (e: Exception) {
            r.release()
            out.delete()
            result.error("failed", e.message, null)
            return
        }
        recorder = r
        file = out
        result.success(null)
    }

    fun stop(result: MethodChannel.Result) {
        val r = recorder
        val out = file
        recorder = null
        file = null
        if (r == null || out == null) {
            result.error("failed", "not recording", null)
            return
        }
        try {
            r.stop()
        } catch (e: RuntimeException) {
            r.release()
            out.delete()
            result.error("failed", e.message, null)
            return
        }
        r.release()
        val bytes = out.readBytes()
        out.delete()
        result.success(mapOf("bytes" to bytes, "mime" to "audio/aac"))
    }

    fun cancel() {
        val r = recorder ?: return
        recorder = null
        try {
            r.stop()
        } catch (_: RuntimeException) {
            // Ghi chưa đủ dài thì stop() báo lỗi; bỏ đoạn này nên không cần xử lý.
        }
        r.release()
        file?.delete()
        file = null
    }
}
