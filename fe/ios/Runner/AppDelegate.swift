import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let voiceNote = VoiceNoteRecorder()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "VoiceNoteRecorder") {
      let channel = FlutterMethodChannel(
        name: "vn.dezon.buildmap/voice", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler { [weak self] call, result in
        self?.voiceNote.handle(call, result: result)
      }
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "JpegEncoder") {
      let channel = FlutterMethodChannel(
        name: "vn.dezon.buildmap/jpeg", binaryMessenger: registrar.messenger())
      channel.setMethodCallHandler(JpegEncoder.handle)
    }
  }
}

/// Nén ảnh RGBA thành JPEG bằng bộ nén của máy, chạy ở luồng riêng.
enum JpegEncoder {
  private static let queue = DispatchQueue(label: "vn.dezon.buildmap.jpeg", qos: .userInitiated)

  static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "encode" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard let args = call.arguments as? [String: Any],
      let rgba = (args["rgba"] as? FlutterStandardTypedData)?.data,
      let width = args["width"] as? Int, let height = args["height"] as? Int,
      width > 0, height > 0, rgba.count >= width * height * 4
    else {
      result(FlutterError(code: "bad_args", message: nil, details: nil))
      return
    }
    let quality = CGFloat(args["quality"] as? Int ?? 85) / 100
    queue.async {
      let data = encode(rgba, width: width, height: height, quality: quality)
      DispatchQueue.main.async {
        if let data = data {
          result(FlutterStandardTypedData(bytes: data))
        } else {
          result(FlutterError(code: "encode_failed", message: nil, details: nil))
        }
      }
    }
  }

  private static func encode(_ rgba: Data, width: Int, height: Int, quality: CGFloat) -> Data? {
    guard let provider = CGDataProvider(data: rgba as CFData),
      let image = CGImage(
        width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32,
        bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(),
        bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
        provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    else { return nil }
    return UIImage(cgImage: image).jpegData(compressionQuality: quality)
  }
}

/// Ghi âm ghi chú thẩm định ra m4a (AAC) trong thư mục tạm, trả về byte khi dừng.
final class VoiceNoteRecorder {
  private var recorder: AVAudioRecorder?
  private let url = FileManager.default.temporaryDirectory
    .appendingPathComponent("voice_note.m4a")

  func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    switch call.method {
    case "start": start(result)
    case "stop": stop(result)
    case "cancel":
      cancel()
      result(nil)
    default: result(FlutterMethodNotImplemented)
    }
  }

  private func start(_ result: @escaping FlutterResult) {
    let session = AVAudioSession.sharedInstance()
    session.requestRecordPermission { granted in
      DispatchQueue.main.async {
        guard granted else {
          result(FlutterError(code: "denied", message: nil, details: nil))
          return
        }
        self.cancel()
        do {
          try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
          try session.setActive(true)
          let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 16000,
            AVNumberOfChannelsKey: 1,
            AVEncoderBitRateKey: 32000,
          ]
          let r = try AVAudioRecorder(url: self.url, settings: settings)
          guard r.record() else {
            result(FlutterError(code: "failed", message: nil, details: nil))
            return
          }
          self.recorder = r
          result(nil)
        } catch {
          result(FlutterError(code: "failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }

  private func stop(_ result: @escaping FlutterResult) {
    guard let r = recorder else {
      result(FlutterError(code: "failed", message: "not recording", details: nil))
      return
    }
    recorder = nil
    r.stop()
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    defer { try? FileManager.default.removeItem(at: url) }
    guard let data = try? Data(contentsOf: url), !data.isEmpty else {
      result(FlutterError(code: "failed", message: nil, details: nil))
      return
    }
    result(["bytes": FlutterStandardTypedData(bytes: data), "mime": "audio/mp4"])
  }

  private func cancel() {
    guard let r = recorder else { return }
    recorder = nil
    r.stop()
    r.deleteRecording()
    try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
  }
}
