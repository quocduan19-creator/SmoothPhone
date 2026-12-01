import 'dart:async';
import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../models/device_snapshot.dart';
import '../models/metric_point.dart';
import '../services/analyzer.dart';
import '../services/device_service.dart';

// Giữ nguyên đường dẫn import cũ: các màn hình đang import MetricPoint từ file này.
export '../models/metric_point.dart';

/// Holds the latest real snapshot, short history for charts, and findings.
class DeviceController extends ChangeNotifier {
  DeviceController(this._service);

  final DeviceService _service;
  static const int maxHistory = 60;
  static const Duration pollInterval = Duration(seconds: 2);

  /// Chuỗi dài (phục vụ phân tích sâu): lấy mẫu thưa, giữ tối đa ~1 giờ.
  static const Duration longInterval = Duration(seconds: 15);
  static const int maxLongHistory = 240;

  Timer? _timer;
  bool _reading = false;

  DeviceSnapshot? snapshot;
  String? error;
  List<Finding> findings = const [];

  /// Được gọi sau mỗi lần đọc thành công (dùng để tự ghi lịch sử cho gói được phép).
  void Function(DeviceSnapshot snapshot, List<Finding> findings)? onSnapshot;

  /// Được gọi khi một cảnh báo mới xuất hiện (dùng để lưu lịch sử cảnh báo cho gói được phép).
  void Function(Finding finding)? onAlert;

  final Queue<MetricPoint> _ram = Queue();
  final Queue<MetricPoint> _cpu = Queue();
  final Queue<MetricPoint> _temp = Queue();
  final Queue<MetricPoint> _ramLong = Queue();
  final Queue<MetricPoint> _batteryLong = Queue();
  DateTime? _lastLongSample;

  List<MetricPoint> get ramHistory => List.unmodifiable(_ram);
  List<MetricPoint> get cpuHistory => List.unmodifiable(_cpu);
  List<MetricPoint> get tempHistory => List.unmodifiable(_temp);

  /// RAM đang dùng (%) theo thời gian, lấy mẫu mỗi [longInterval].
  List<MetricPoint> get ramLong => List.unmodifiable(_ramLong);

  /// Mức pin (%) chỉ trong một đợt xả pin liên tục. Bị xóa khi cắm sạc.
  List<MetricPoint> get batteryLong => List.unmodifiable(_batteryLong);

  /// Anomaly alerts raised while monitoring (deduplicated by finding id).
  final List<Finding> alerts = [];
  final Set<String> _alerted = {};

  Severity get overall => Analyzer.overall(findings);

  void start() {
    refresh();
    _timer?.cancel();
    _timer = Timer.periodic(pollInterval, (_) => refresh());
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  Future<void> refresh() async {
    if (_reading) return;
    _reading = true;
    try {
      final s = await _service.read();
      snapshot = s;
      error = null;
      findings = Analyzer.analyze(s);
      _record(s);
      _recordLong(s);
      _raiseAlerts();
      onSnapshot?.call(s, findings);
    } on DeviceReadException catch (e) {
      error = e.message;
    } catch (e) {
      error = 'Lỗi không xác định: $e';
    } finally {
      _reading = false;
      notifyListeners();
    }
  }

  void _record(DeviceSnapshot s) {
    void push(Queue<MetricPoint> q, double? v) {
      if (v == null) return;
      q.add(MetricPoint(s.timestamp, v));
      while (q.length > maxHistory) {
        q.removeFirst();
      }
    }

    final ram = s.ramUsedFraction;
    push(_ram, ram == null ? null : ram * 100);
    push(_cpu, s.cpuUsagePercent);
    push(_temp, s.batteryTemperatureC);
  }

  void _recordLong(DeviceSnapshot s) {
    // Cắm sạc làm đứt đợt xả pin: bắt đầu lại để tốc độ hao pin không bị sai.
    if (s.batteryCharging == true) {
      _batteryLong.clear();
    }
    final last = _lastLongSample;
    if (last != null && s.timestamp.difference(last) < longInterval) return;
    _lastLongSample = s.timestamp;

    void push(Queue<MetricPoint> q, double? v) {
      if (v == null) return;
      q.add(MetricPoint(s.timestamp, v));
      while (q.length > maxLongHistory) {
        q.removeFirst();
      }
    }

    final ram = s.ramUsedFraction;
    push(_ramLong, ram == null ? null : ram * 100);
    if (s.batteryCharging != true) {
      push(_batteryLong, s.batteryLevel?.toDouble());
    }
  }

  void _raiseAlerts() {
    final activeIds = findings.map((f) => f.id).toSet();
    // Allow an alert to fire again once the condition has cleared.
    _alerted.removeWhere((id) => !activeIds.contains(id));
    for (final f in findings) {
      if (f.severity == Severity.info) continue;
      if (_alerted.add(f.id)) {
        alerts.insert(0, f);
        if (alerts.length > 20) alerts.removeLast();
        onAlert?.call(f);
      }
    }
  }

  void clearAlerts() {
    alerts.clear();
    notifyListeners();
  }

  Future<int?> clearOwnCache() async {
    final freed = await _service.clearOwnCache();
    await refresh();
    return freed;
  }

  Future<bool> openSettings(String target) => _service.openSettings(target);

  @override
  void dispose() {
    stop();
    super.dispose();
  }
}
