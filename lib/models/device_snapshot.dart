/// A single real reading of the device state.
///
/// Every metric is nullable on purpose: `null` means "the operating system does
/// not expose this value to apps". The UI must show that as unavailable and must
/// never substitute an invented number.
class DeviceSnapshot {
  const DeviceSnapshot({
    required this.timestamp,
    required this.deviceName,
    required this.osName,
    required this.osVersion,
    this.ramTotalBytes,
    this.ramAvailableBytes,
    this.lowMemory,
    this.storageTotalBytes,
    this.storageFreeBytes,
    this.appCacheBytes,
    this.batteryLevel,
    this.batteryCharging,
    this.batteryTemperatureC,
    this.batteryHealth,
    this.lowPowerMode,
    this.thermalState,
    this.cpuUsagePercent,
    this.cpuCores,
  });

  final DateTime timestamp;
  final String deviceName;
  final String osName;
  final String osVersion;

  final int? ramTotalBytes;
  final int? ramAvailableBytes;
  final bool? lowMemory;

  final int? storageTotalBytes;
  final int? storageFreeBytes;
  final int? appCacheBytes;

  final int? batteryLevel;
  final bool? batteryCharging;
  final double? batteryTemperatureC;
  final String? batteryHealth;
  final bool? lowPowerMode;

  /// One of: nominal, fair, serious, critical (or null when unavailable).
  final String? thermalState;

  final double? cpuUsagePercent;
  final int? cpuCores;

  int? get ramUsedBytes => (ramTotalBytes != null && ramAvailableBytes != null)
      ? ramTotalBytes! - ramAvailableBytes!
      : null;

  double? get ramUsedFraction {
    final used = ramUsedBytes;
    final total = ramTotalBytes;
    if (used == null || total == null || total == 0) return null;
    return (used / total).clamp(0.0, 1.0);
  }

  int? get storageUsedBytes =>
      (storageTotalBytes != null && storageFreeBytes != null)
          ? storageTotalBytes! - storageFreeBytes!
          : null;

  double? get storageUsedFraction {
    final used = storageUsedBytes;
    final total = storageTotalBytes;
    if (used == null || total == null || total == 0) return null;
    return (used / total).clamp(0.0, 1.0);
  }

  bool get isAndroid => osName.toLowerCase() == 'android';
  bool get isIOS => osName.toLowerCase() == 'ios';

  factory DeviceSnapshot.fromMap(Map<Object?, Object?> m, DateTime now) {
    int? asInt(Object? v) => v is num ? v.toInt() : null;
    double? asDouble(Object? v) => v is num ? v.toDouble() : null;
    bool? asBool(Object? v) => v is bool ? v : null;
    String? asString(Object? v) => v is String && v.isNotEmpty ? v : null;

    return DeviceSnapshot(
      timestamp: now,
      deviceName: asString(m['deviceName']) ?? 'Unknown device',
      osName: asString(m['osName']) ?? 'Unknown',
      osVersion: asString(m['osVersion']) ?? '',
      ramTotalBytes: asInt(m['ramTotalBytes']),
      ramAvailableBytes: asInt(m['ramAvailableBytes']),
      lowMemory: asBool(m['lowMemory']),
      storageTotalBytes: asInt(m['storageTotalBytes']),
      storageFreeBytes: asInt(m['storageFreeBytes']),
      appCacheBytes: asInt(m['appCacheBytes']),
      batteryLevel: asInt(m['batteryLevel']),
      batteryCharging: asBool(m['batteryCharging']),
      batteryTemperatureC: asDouble(m['batteryTemperatureC']),
      batteryHealth: asString(m['batteryHealth']),
      lowPowerMode: asBool(m['lowPowerMode']),
      thermalState: asString(m['thermalState']),
      cpuUsagePercent: asDouble(m['cpuUsagePercent']),
      cpuCores: asInt(m['cpuCores']),
    );
  }
}

/// Severity used by findings and alerts.
enum Severity { info, warning, critical }

/// One honest observation derived from a real [DeviceSnapshot].
class Finding {
  const Finding({
    required this.id,
    required this.severity,
    required this.title,
    required this.detail,
    this.action,
  });

  final String id;
  final Severity severity;
  final String title;
  final String detail;

  /// What the user can do. The app never performs it automatically.
  final String? action;
}
