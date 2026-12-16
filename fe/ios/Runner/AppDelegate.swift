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
