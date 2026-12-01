import Flutter
import UIKit

/// Real device metrics for SmoothPhone AI on iOS.
///
/// iOS sandboxing hides many values from apps. Anything not exposed is returned
/// as nil (null in Dart) and the UI shows it as unavailable. Never estimated.
/// - System-wide free RAM: not exposed (only total physical memory is).
/// - System-wide CPU usage: not exposed.
/// - Battery temperature: not exposed (only ProcessInfo.thermalState).
@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)

    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "smoothphone/device",
        binaryMessenger: controller.binaryMessenger
      )
      channel.setMethodCallHandler { [weak self] call, result in
        guard let self = self else { return }
        switch call.method {
        case "getSnapshot":
          result(self.snapshot())
        case "clearOwnCache":
          result(self.clearOwnCache())
        case "openSettings":
          // iOS only allows opening this app's own settings page.
          if let url = URL(string: UIApplication.openSettingsURLString),
             UIApplication.shared.canOpenURL(url) {
            let target = (call.arguments as? [String: Any])?["target"] as? String ?? "app"
            if target == "app" {
              UIApplication.shared.open(url)
              result(true)
              return
            }
          }
          result(false)
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  private func snapshot() -> [String: Any] {
    var map: [String: Any] = [:]
    let device = UIDevice.current
    device.isBatteryMonitoringEnabled = true

    map["deviceName"] = modelIdentifier()
    map["osName"] = "iOS"
    map["osVersion"] = device.systemVersion
    map["cpuCores"] = ProcessInfo.processInfo.activeProcessorCount

    // Total physical memory only. Free system RAM is not available to apps.
    map["ramTotalBytes"] = Int(ProcessInfo.processInfo.physicalMemory)

    let home = URL(fileURLWithPath: NSHomeDirectory())
    if let v = try? home.resourceValues(forKeys: [
      .volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey,
    ]) {
      if let total = v.volumeTotalCapacity { map["storageTotalBytes"] = total }
      if let free = v.volumeAvailableCapacityForImportantUsage {
        map["storageFreeBytes"] = Int(free)
      }
    }
    map["appCacheBytes"] = cacheSize()

    if device.batteryLevel >= 0 {
      map["batteryLevel"] = Int((device.batteryLevel * 100).rounded())
    }
    switch device.batteryState {
    case .charging, .full: map["batteryCharging"] = true
    case .unplugged: map["batteryCharging"] = false
    default: break
    }

    map["lowPowerMode"] = ProcessInfo.processInfo.isLowPowerModeEnabled
    switch ProcessInfo.processInfo.thermalState {
    case .nominal: map["thermalState"] = "nominal"
    case .fair: map["thermalState"] = "fair"
    case .serious: map["thermalState"] = "serious"
    case .critical: map["thermalState"] = "critical"
    @unknown default: break
    }
    return map
  }

  private func modelIdentifier() -> String {
    var sys = utsname()
    uname(&sys)
    let id = withUnsafePointer(to: &sys.machine) {
      $0.withMemoryRebound(to: CChar.self, capacity: 1) { String(cString: $0) }
    }
    return id.hasPrefix("iPhone") || id.hasPrefix("iPad") ? "Apple \(id)" : "Apple iOS device"
  }

  private var cachesURL: URL? {
    FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first
  }

  private func cacheSize() -> Int {
    guard let url = cachesURL,
          let e = FileManager.default.enumerator(
            at: url, includingPropertiesForKeys: [.fileSizeKey]) else { return 0 }
    var total = 0
    for case let f as URL in e {
      total += (try? f.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
    }
    return total
  }

  /// Deletes only this app's own caches directory contents. Returns bytes freed.
  private func clearOwnCache() -> Int {
    let before = cacheSize()
    if let url = cachesURL,
       let items = try? FileManager.default.contentsOfDirectory(at: url, includingPropertiesForKeys: nil) {
      for item in items { try? FileManager.default.removeItem(at: item) }
    }
    return before
  }
}
