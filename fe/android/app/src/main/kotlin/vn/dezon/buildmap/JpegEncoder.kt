package vn.dezon.buildmap

import android.graphics.Bitmap
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.nio.ByteBuffer
import java.util.concurrent.Executors

/** Nén ảnh RGBA thành JPEG bằng bộ nén của máy, chạy ở luồng riêng (nhanh hơn nhiều lần nén bằng Dart). */
object JpegEncoder {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        if (call.method != "encode") {
            result.notImplemented()
            return
        }
        val rgba = call.argument<ByteArray>("rgba")
        val width = call.argument<Int>("width") ?: 0
        val height = call.argument<Int>("height") ?: 0
        val quality = call.argument<Int>("quality") ?: 85
        if (rgba == null || width <= 0 || height <= 0 || rgba.size < width * height * 4) {
            result.error("bad_args", null, null)
            return
        }
        worker.execute {
            try {
                val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
                bitmap.copyPixelsFromBuffer(ByteBuffer.wrap(rgba, 0, width * height * 4))
                val out = ByteArrayOutputStream(rgba.size / 8)
                val ok = bitmap.compress(Bitmap.CompressFormat.JPEG, quality, out)
                bitmap.recycle()
                val bytes = out.toByteArray()
                main.post {
                    if (ok && bytes.isNotEmpty()) result.success(bytes)
                    else result.error("encode_failed", null, null)
                }
            } catch (e: Throwable) {
                main.post { result.error("encode_failed", e.message, null) }
            }
        }
    }
}
