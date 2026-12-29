import CoreLocation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var compassHandler: CompassStreamHandler?
  private var compassChannel: FlutterEventChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let handler = CompassStreamHandler()
    let channel = FlutterEventChannel(
      name: "davening/compass",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setStreamHandler(handler)
    compassHandler = handler
    compassChannel = channel
  }
}

private final class CompassStreamHandler: NSObject, FlutterStreamHandler, CLLocationManagerDelegate {
  private var eventSink: FlutterEventSink?
  private var locationManager: CLLocationManager?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    if !CLLocationManager.headingAvailable() {
      events(["available": false])
      return nil
    }
    eventSink = events
    let manager = locationManager ?? CLLocationManager()
    manager.headingFilter = 1.0
    manager.delegate = self
    locationManager = manager
    manager.startUpdatingHeading()
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    locationManager?.stopUpdatingHeading()
    locationManager?.delegate = nil
    eventSink = nil
    return nil
  }

  func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
    guard let sink = eventSink else { return }
    let hasTrue = newHeading.trueHeading >= 0
    let heading = hasTrue ? newHeading.trueHeading : newHeading.magneticHeading
    if heading < 0 { return }
    let needsCalibration = newHeading.headingAccuracy < 0 || newHeading.headingAccuracy > 25
    sink([
      "available": true,
      "heading": heading,
      "isTrueNorth": hasTrue,
      "accuracy": newHeading.headingAccuracy,
      "needsCalibration": needsCalibration,
    ])
  }
}
