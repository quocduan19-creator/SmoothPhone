import '../core/format.dart';
import '../models/device_snapshot.dart';

/// Turns a real [DeviceSnapshot] into honest findings.
///
/// Rules only fire when the underlying value was actually measured. A missing
/// value (null) never produces a finding and never defaults to a guess.
class Analyzer {
  static const double ramHigh = 0.85;
  static const double ramCritical = 0.93;
  static const double storageHigh = 0.85;
  static const double storageCritical = 0.95;
  static const double cpuHigh = 85;
  static const double tempWarmC = 40;
  static const double tempHotC = 45;

  static List<Finding> analyze(DeviceSnapshot s) {
    final out = <Finding>[];

    final ram = s.ramUsedFraction;
    if (s.lowMemory == true) {
      out.add(const Finding(
        id: 'ram_low_flag',
        severity: Severity.critical,
        title: 'Hệ điều hành báo thiếu RAM',
        detail: 'Android đang đánh dấu thiết bị ở trạng thái bộ nhớ thấp, '
            'ứng dụng nền có thể bị dừng và ứng dụng mở lại chậm hơn.',
        action: 'Tự đóng các ứng dụng bạn không dùng từ màn hình đa nhiệm.',
      ));
    } else if (ram != null && ram >= ramCritical) {
      out.add(Finding(
        id: 'ram_critical',
        severity: Severity.critical,
        title: 'RAM gần đầy (${formatPercent(ram)})',
        detail: 'Chỉ còn ${formatBytes(s.ramAvailableBytes)} khả dụng. '
            'Đây là nguyên nhân phổ biến gây giật khi chuyển ứng dụng.',
        action: 'Đóng bớt ứng dụng nặng (trò chơi, trình duyệt nhiều tab).',
      ));
    } else if (ram != null && ram >= ramHigh) {
      out.add(Finding(
        id: 'ram_high',
        severity: Severity.warning,
        title: 'RAM đang dùng cao (${formatPercent(ram)})',
        detail: 'Còn ${formatBytes(s.ramAvailableBytes)} khả dụng.',
        action: 'Cân nhắc đóng bớt ứng dụng chạy nền.',
      ));
    }

    final st = s.storageUsedFraction;
    if (st != null && st >= storageCritical) {
      out.add(Finding(
        id: 'storage_critical',
        severity: Severity.critical,
        title: 'Bộ nhớ gần đầy (${formatPercent(st)})',
        detail: 'Chỉ còn ${formatBytes(s.storageFreeBytes)} trống. '
            'Bộ nhớ đầy làm ứng dụng và hệ thống ghi dữ liệu chậm.',
        action: 'Xóa ảnh/video trùng, ứng dụng không dùng, tệp tải xuống.',
      ));
    } else if (st != null && st >= storageHigh) {
      out.add(Finding(
        id: 'storage_high',
        severity: Severity.warning,
        title: 'Bộ nhớ còn ít (${formatBytes(s.storageFreeBytes)} trống)',
        detail: 'Nên giữ trống tối thiểu khoảng 15% dung lượng để máy hoạt động ổn định.',
        action: 'Mở màn hình Dọn dẹp để xem hướng dẫn.',
      ));
    }

    final cpu = s.cpuUsagePercent;
    if (cpu != null && cpu >= cpuHigh) {
      out.add(Finding(
        id: 'cpu_high',
        severity: Severity.warning,
        title: 'CPU đang tải cao (${cpu.round()}%)',
        detail: 'Có tác vụ đang chiếm nhiều CPU, có thể gây giật và nóng máy.',
        action: 'Kiểm tra ứng dụng đang mở và tác vụ đồng bộ nền.',
      ));
    }

    final temp = s.batteryTemperatureC;
    if (temp != null && temp >= tempHotC) {
      out.add(Finding(
        id: 'temp_hot',
        severity: Severity.critical,
        title: 'Pin nóng bất thường (${temp.toStringAsFixed(1)}°C)',
        detail: 'Nhiệt độ cao khiến hệ thống tự giảm xung nhịp, gây giật lag.',
        action: 'Ngừng sạc/chơi game, tháo ốp lưng, để máy nơi thoáng mát.',
      ));
    } else if (temp != null && temp >= tempWarmC) {
      out.add(Finding(
        id: 'temp_warm',
        severity: Severity.warning,
        title: 'Pin đang ấm (${temp.toStringAsFixed(1)}°C)',
        detail: 'Nhiệt độ cao kéo dài có thể làm giảm hiệu năng và tuổi thọ pin.',
        action: 'Tránh vừa sạc vừa chơi game.',
      ));
    }

    final thermal = s.thermalState;
    if (thermal == 'serious' || thermal == 'critical') {
      out.add(Finding(
        id: 'thermal_throttle',
        severity: Severity.critical,
        title: 'Hệ thống đang hạn chế hiệu năng vì nhiệt',
        detail: 'Trạng thái nhiệt của hệ điều hành: $thermal. '
            'Máy sẽ giảm tốc để hạ nhiệt.',
        action: 'Cho máy nghỉ và làm mát trước khi tiếp tục.',
      ));
    }

    if (s.lowPowerMode == true) {
      out.add(const Finding(
        id: 'low_power',
        severity: Severity.info,
        title: 'Chế độ tiết kiệm pin đang bật',
        detail: 'Chế độ này chủ động giảm hiệu năng CPU để tiết kiệm pin.',
        action: 'Tắt trong Cài đặt nếu bạn cần hiệu năng tối đa.',
      ));
    }

    final level = s.batteryLevel;
    if (level != null && level <= 15 && s.batteryCharging != true) {
      out.add(Finding(
        id: 'battery_low',
        severity: Severity.warning,
        title: 'Pin yếu ($level%)',
        detail: 'Khi pin thấp, một số máy giảm hiệu năng để tiết kiệm điện.',
        action: 'Cắm sạc.',
      ));
    }

    return out;
  }

  /// Overall status derived only from [findings].
  static Severity overall(List<Finding> findings) {
    if (findings.any((f) => f.severity == Severity.critical)) return Severity.critical;
    if (findings.any((f) => f.severity == Severity.warning)) return Severity.warning;
    return Severity.info;
  }
}
