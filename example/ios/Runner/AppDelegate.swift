import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let media = MediaObserver()

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let messenger = engineBridge.pluginRegistry.registrar(forPlugin: "ExampleMedia")?.messenger() else { return }
    // Render the same UIKit symbols as the standalone iOS example. Flutter
    // caches each monochrome mask and applies the current control tint.
    FlutterMethodChannel(name: "live.example/symbols", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        let size: CGFloat = call.method == "person.crop.circle.fill" ? 120 : 40
        let config = UIImage.SymbolConfiguration(pointSize: size, weight: .medium)
        guard let symbol = UIImage(systemName: call.method, withConfiguration: config) else {
          result(nil)
          return
        }
        let renderer = UIGraphicsImageRenderer(size: symbol.size)
        let data = renderer.pngData { _ in
          symbol.withTintColor(.black, renderingMode: .alwaysOriginal)
            .draw(in: CGRect(origin: .zero, size: symbol.size))
        }
        result(FlutterStandardTypedData(bytes: data))
      }
    FlutterEventChannel(name: "live.example/events", binaryMessenger: messenger)
      .setStreamHandler(media)
    FlutterMethodChannel(name: "live.example/media", binaryMessenger: messenger)
      .setMethodCallHandler { [weak self] call, result in
        switch call.method {
        case "screen":
          self?.media.keepAwake(call.arguments as? Bool == true)
        case "focus":
          // AtomicXCore manages the iOS audio session.
          break
        default:
          result(FlutterMethodNotImplemented)
          return
        }
        result(nil)
      }
  }
}

private final class MediaObserver: NSObject, FlutterStreamHandler {
  private var tokens: [NSObjectProtocol] = []
  private var sink: FlutterEventSink?
  private var previousIdleSetting: Bool?
  private var interrupted = false

  func keepAwake(_ enabled: Bool) {
    let app = UIApplication.shared
    if enabled {
      if previousIdleSetting == nil { previousIdleSetting = app.isIdleTimerDisabled }
      app.isIdleTimerDisabled = true
    } else if let previousIdleSetting {
      app.isIdleTimerDisabled = previousIdleSetting
      self.previousIdleSetting = nil
    }
  }

  private func send(removed: Bool = false) {
    let headphones: Set<AVAudioSession.Port> = [.headphones, .bluetoothA2DP, .bluetoothLE, .bluetoothHFP, .usbAudio]
    let connected = AVAudioSession.sharedInstance().currentRoute.outputs.contains { headphones.contains($0.portType) }
    sink?(["headphones": connected, "removed": removed, "interrupted": interrupted,
           "solid": UIAccessibility.isReduceTransparencyEnabled])
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    sink = events
    let center = NotificationCenter.default
    tokens = [
      center.addObserver(forName: UIAccessibility.reduceTransparencyStatusDidChangeNotification,
                         object: nil, queue: .main) { [weak self] _ in self?.send() },
      center.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] event in
        let reason = event.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
        self?.send(removed: reason == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue)
      },
      center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] event in
        guard let raw = event.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt else { return }
        self?.interrupted = raw == AVAudioSession.InterruptionType.began.rawValue
        self?.send()
      },
    ]
    send()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    for token in tokens { NotificationCenter.default.removeObserver(token) }
    tokens.removeAll()
    interrupted = false
    sink = nil
    keepAwake(false)
    return nil
  }
}
