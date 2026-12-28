import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    let result = super.application(application, didFinishLaunchingWithOptions: launchOptions)
    // Without this, iOS never asks the notifications plugin how to present an
    // alert while the app is open, so the set timer's sound is dropped.
    UNUserNotificationCenter.current().delegate = self
    let isDark = UITraitCollection.current.userInterfaceStyle == .dark
    self.window?.backgroundColor = isDark ? .black : .white
    return result
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
  }
}
