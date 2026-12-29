import AppIntents
import AVFAudio
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  private var playbackTriggers: PlaybackTriggers?

  // Shortcuts can launch the process before there is a window. The scene
  // later adopts this engine so the app never creates a second player.
  private(set) lazy var readerEngine: FlutterEngine = {
    let engine = FlutterEngine(name: "Al-Furqan", project: nil, allowHeadlessExecution: true)
    engine.run()
    GeneratedPluginRegistrant.register(with: engine)
    let messenger = engine.binaryMessenger
    playbackTriggers = PlaybackTriggers(messenger: messenger)
    FlutterMethodChannel(name: "al_furqan/storage", binaryMessenger: messenger)
      .setMethodCallHandler { call, result in
        if call.method == "nowPlayingArtwork" {
          // The asset catalog alone does not expose the full-size icon as a file.
          let icon = Bundle.main.url(forResource: "Icon-App-1024x1024@1x", withExtension: "png")
            ?? Bundle.main.url(forResource: "AppIcon60x60@2x", withExtension: "png")
          result(icon?.path)
          return
        }
        guard call.method == "capacity" else { result(FlutterMethodNotImplemented); return }
        do {
          let disk = try FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
          result([disk[.systemFreeSize], disk[.systemSize]])
        } catch {
          result(FlutterError(code: "storage", message: nil, details: nil))
        }
      }
    return engine
  }()

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    _ = readerEngine
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

@objc(ReaderSceneDelegate) class ReaderSceneDelegate: FlutterSceneDelegate {
  override func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
                      options connectionOptions: UIScene.ConnectionOptions) {
    guard let windowScene = scene as? UIWindowScene,
          let app = UIApplication.shared.delegate as? AppDelegate else { return }
    let engine = app.readerEngine
    let window = UIWindow(windowScene: windowScene)
    window.rootViewController = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
    self.window = window
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    window.makeKeyAndVisible()
  }
}

@available(iOS 17.0, *)
struct BluetoothRecitationIntent: AudioPlaybackIntent {
  static var title: LocalizedStringResource = "Al-Furqan · Bluetooth"
  static var openAppWhenRun: Bool { false }

  @MainActor
  func perform() async throws -> some IntentResult {
    guard let app = UIApplication.shared.delegate as? AppDelegate else {
      throw CocoaError(.featureUnsupported)
    }
    let channel = FlutterMethodChannel(
      name: "al_furqan/bluetooth_playback", binaryMessenger: app.readerEngine.binaryMessenger)
    // Flutter buffers the first invocation until the Dart handler is ready.
    let started: Bool = await withCheckedContinuation { continuation in
      channel.invokeMethod("resume", arguments: nil) { value in
        continuation.resume(returning: value as? Bool ?? false)
      }
    }
    if !started { throw CocoaError(.featureUnsupported) }
    return .result()
  }
}


/// Observe the resulting media volume, leaving the hardware buttons and
/// system volume UI entirely under iOS control.
@MainActor
private final class PlaybackTriggers: NSObject {
  private let channel: FlutterMethodChannel
  private let audio = AVAudioSession.sharedInstance()
  private var volume: NSKeyValueObservation?
  private var enabled = false
  private var interrupted = false
  private var connected = false

  init(messenger: FlutterBinaryMessenger) {
    channel = FlutterMethodChannel(name: "al_furqan/bluetooth_playback", binaryMessenger: messenger)
    super.init()
    channel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "configure" else { result(FlutterMethodNotImplemented); return }
      self?.configure(call.arguments as? Bool == true)
      result(nil)
    }
    let center = NotificationCenter.default
    center.addObserver(self, selector: #selector(active), name: UIScene.didActivateNotification, object: nil)
    center.addObserver(self, selector: #selector(routeChanged), name: AVAudioSession.routeChangeNotification, object: audio)
    center.addObserver(self, selector: #selector(interruption), name: AVAudioSession.interruptionNotification, object: audio)
  }

  private var routed: Bool {
    audio.currentRoute.outputs.contains { [.bluetoothA2DP, .bluetoothLE, .carAudio].contains($0.portType) }
  }

  private var canStart: Bool {
    enabled && routed && !interrupted && !audio.isOtherAudioPlaying &&
      audio.category != .record && audio.category != .playAndRecord
  }

  private func configure(_ value: Bool) {
    guard enabled != value else { return }
    enabled = value
    volume?.invalidate()
    volume = nil
    guard enabled else { return }
    connected = routed
    volume = audio.observe(\.outputVolume, options: [.old, .new]) { [weak self] _, change in
      guard let old = change.oldValue, let new = change.newValue, old != new, new > 0 else { return }
      DispatchQueue.main.async { [weak self] in
        self?.requestPlayback("volumeChanged")
      }
    }
    prepareVolumeObservation()
  }

  @objc nonisolated private func routeChanged(_ note: Notification) {
    DispatchQueue.main.async { [weak self] in self?.updateRoute() }
  }

  private func updateRoute() {
    let wasConnected = connected
    connected = routed
    guard enabled, connected, !wasConnected else { return }
    prepareVolumeObservation()
    requestPlayback("bluetoothConnected")
  }

  // Protect only a real playback request while Flutter restores the verse.
  // Entering the background never requests playback or starts a task.
  private func requestPlayback(_ event: String) {
    guard canStart else { return }
    let task = PlaybackStartupTask()
    task.begin()
    channel.invokeMethod(event, arguments: nil) { _ in task.finish() }
  }

  private func prepareVolumeObservation() {
    // Only activate the initial ambient session. Never reconfigure a live
    // player, a microphone session or another app's audio.
    guard canStart, audio.category == .soloAmbient || audio.category == .ambient else { return }
    do {
      if audio.category == .soloAmbient { try audio.setCategory(.ambient) }
      try audio.setActive(true)
    } catch {
      NSLog("Al-Furqan: media volume observation unavailable (%ld)", (error as NSError).code)
    }
  }

  @objc private func interruption(_ note: Notification) {
    guard let type = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt else { return }
    interrupted = type == AVAudioSession.InterruptionType.began.rawValue
  }

  @objc private func active(_ note: Notification) {
    interrupted = false
    prepareVolumeObservation()
  }
}

@MainActor
private final class PlaybackStartupTask {
  private var identifier = UIBackgroundTaskIdentifier.invalid

  func begin() {
    identifier = UIApplication.shared.beginBackgroundTask(withName: "Recitation startup") { [weak self] in
      self?.finish()
    }
  }

  func finish() {
    guard identifier != .invalid else { return }
    UIApplication.shared.endBackgroundTask(identifier)
    identifier = .invalid
  }
}
