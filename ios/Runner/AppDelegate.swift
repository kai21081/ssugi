import Flutter
import Speech
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SsugiSpeech") {
      SpeechChannel.register(messenger: registrar.messenger())
    }
  }
}

/// Works out what a recording says, for 받아쓰기 with the learner's own
/// recordings (lib/src/services/speech_transcriber.dart). Runs on the device
/// when it supports the language offline; otherwise Apple's servers do it.
final class SpeechChannel {
  private static var channel: FlutterMethodChannel?
  private static var recognizer: SFSpeechRecognizer?
  private static var task: SFSpeechRecognitionTask?

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "ssugi/speech", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "transcribe",
        let args = call.arguments as? [String: Any],
        let path = args["path"] as? String
      else {
        result(FlutterMethodNotImplemented)
        return
      }
      let locale = args["locale"] as? String ?? "ko-KR"
      SFSpeechRecognizer.requestAuthorization { status in
        DispatchQueue.main.async {
          guard status == .authorized else {
            result(FlutterError(code: "denied", message: "Speech recognition is not allowed", details: nil))
            return
          }
          transcribe(path: path, locale: locale, result: result)
        }
      }
    }
    self.channel = channel
  }

  private static func transcribe(path: String, locale: String, result: @escaping FlutterResult) {
    guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: locale)),
      recognizer.isAvailable
    else {
      result(FlutterError(code: "unavailable", message: "No speech recognition for \(locale)", details: nil))
      return
    }
    task?.cancel()
    let request = SFSpeechURLRecognitionRequest(url: URL(fileURLWithPath: path))
    request.shouldReportPartialResults = false
    request.taskHint = .dictation
    if recognizer.supportsOnDeviceRecognition {
      request.requiresOnDeviceRecognition = true
    }
    self.recognizer = recognizer
    var answered = false
    task = recognizer.recognitionTask(with: request) { recognition, error in
      DispatchQueue.main.async {
        if answered { return }
        if let recognition = recognition, recognition.isFinal {
          answered = true
          result(recognition.bestTranscription.formattedString)
        } else if let error = error {
          answered = true
          result(FlutterError(code: "failed", message: error.localizedDescription, details: nil))
        }
      }
    }
  }
}
