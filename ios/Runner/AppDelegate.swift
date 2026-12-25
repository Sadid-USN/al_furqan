import Flutter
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
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "ReaderStorage") else { return }
    FlutterMethodChannel(name: "al_furqan/storage", binaryMessenger: registrar.messenger())
      .setMethodCallHandler { call, result in
        guard call.method == "capacity" else { result(FlutterMethodNotImplemented); return }
        do {
          let disk = try FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory())
          result([disk[.systemFreeSize], disk[.systemSize]])
        } catch {
          result(FlutterError(code: "storage", message: nil, details: nil))
        }
      }
  }
}
