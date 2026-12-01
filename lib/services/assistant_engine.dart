import '../core/format.dart';
import '../models/device_snapshot.dart';
import 'analyzer.dart';

/// On-device, rule-based assistant. No network and no API key.
/// Answers are built from the real [DeviceSnapshot]; when a value is not
/// available it says so instead of guessing.
class AssistantEngine {
  static const suggestions = [
    'Tại sao máy tôi bị giật lag?',
    'RAM của tôi thế nào?',
    'Bộ nhớ còn bao nhiêu?',
    'Pin và nhiệt độ ra sao?',
    'RAM, CPU, thermal là gì?',
  ];

  static String reply(String question, DeviceSnapshot? s) {
    final q = question.toLowerCase();

    if (_has(q, ['là gì', 'giải thích', 'nghĩa'])) {
      final e = _explain(q);
      if (e != null) return e;
    }
    if (s == null) {
      return 'Mình chưa đọc được dữ liệu thiết bị nên chưa thể phân tích. '
          'Hãy mở tab Tổng quan và thử lại.';
    }
    if (_has(q, ['giật', 'lag', 'chậm', 'đơ', 'treo'])) return _lag(s);
    if (_has(q, ['ram', 'bộ nhớ trong', 'memory'])) return _ram(s);
    if (_has(q, ['lưu trữ', 'dung lượng', 'bộ nhớ', 'storage', 'đầy'])) return _storage(s);
    if (_has(q, ['pin', 'battery', 'sạc'])) return _battery(s);
    if (_has(q, ['nóng', 'nhiệt', 'nhiet', 'thermal'])) return _heat(s);
    if (_has(q, ['game', 'chơi', 'fps'])) {
      return 'Mình không đo được FPS của trò chơi khác nên không thể hứa tăng FPS. '
          'Điều mình làm được là theo dõi nhiệt độ/pin/RAM và gợi ý giảm đồ họa, '
          'tháo ốp lưng, không vừa sạc vừa chơi. Mở Gaming Mode ở tab Tổng quan để xem.';
    }
    return 'Mình có thể phân tích giật lag, RAM, bộ nhớ, pin, nhiệt độ hoặc giải thích '
        'các thông số. Bạn muốn hỏi mục nào?';
  }

  static bool _has(String q, List<String> words) => words.any(q.contains);

  static String _lag(DeviceSnapshot s) {
    final findings = Analyzer.analyze(s).where((f) => f.severity != Severity.info).toList();
    if (findings.isEmpty) {
      return 'Từ số liệu hiện tại mình không thấy nguyên nhân rõ ràng: RAM, bộ nhớ và nhiệt độ '
          'đều trong ngưỡng ổn. Nếu vẫn giật, thử khởi động lại máy, cập nhật ứng dụng/hệ điều hành, '
          'và để ý xem lag xảy ra ở ứng dụng nào cụ thể.';
    }
    final b = StringBuffer('Các nguyên nhân có thể gây giật lag dựa trên số liệu thật:\n');
    for (final f in findings) {
      b.writeln('• ${f.title}. ${f.action ?? ''}');
    }
    return b.toString().trim();
  }

  static String _ram(DeviceSnapshot s) {
    if (s.ramTotalBytes == null) return 'Thiết bị không cung cấp thông tin RAM cho ứng dụng.';
    if (s.ramAvailableBytes == null) {
      return 'Máy có ${formatBytes(s.ramTotalBytes)} RAM. iOS không cho ứng dụng biết RAM đang dùng '
          'của toàn hệ thống nên mình không thể nói còn bao nhiêu. iOS tự quản lý RAM và đóng '
          'ứng dụng nền khi cần.';
    }
    final pct = formatPercent(s.ramUsedFraction);
    return 'RAM đang dùng $pct (${formatBytes(s.ramUsedBytes)} / ${formatBytes(s.ramTotalBytes)}), '
        'còn ${formatBytes(s.ramAvailableBytes)} khả dụng. RAM đã dùng nhiều không phải lúc nào cũng xấu: '
        'hệ điều hành cố ý giữ ứng dụng trong RAM để mở lại nhanh. Chỉ đáng lo khi gần đầy.';
  }

  static String _storage(DeviceSnapshot s) {
    if (s.storageTotalBytes == null) return 'Thiết bị không cung cấp thông tin bộ nhớ.';
    final pct = formatPercent(s.storageUsedFraction);
    return 'Bộ nhớ đã dùng $pct, còn ${formatBytes(s.storageFreeBytes)} trống trên '
        '${formatBytes(s.storageTotalBytes)}. Nên giữ trống ít nhất khoảng 15% để máy chạy ổn định. '
        'Xem tab Lưu trữ để có hướng dẫn dọn dẹp.';
  }

  static String _battery(DeviceSnapshot s) {
    if (s.batteryLevel == null) return 'Thiết bị không cung cấp mức pin.';
    final b = StringBuffer('Pin ${s.batteryLevel}%${s.batteryCharging == true ? ', đang sạc' : ''}.');
    if (s.batteryTemperatureC != null) {
      b.write(' Nhiệt độ pin ${s.batteryTemperatureC!.toStringAsFixed(1)}°C.');
    } else {
      b.write(' Hệ điều hành không cung cấp nhiệt độ pin.');
    }
    if (s.lowPowerMode == true) b.write(' Chế độ tiết kiệm pin đang bật nên hiệu năng bị giảm có chủ ý.');
    return b.toString();
  }

  static String _heat(DeviceSnapshot s) {
    final parts = <String>[];
    if (s.batteryTemperatureC != null) {
      parts.add('nhiệt độ pin ${s.batteryTemperatureC!.toStringAsFixed(1)}°C');
    }
    if (s.thermalState != null) parts.add('trạng thái nhiệt hệ thống: ${s.thermalState}');
    if (parts.isEmpty) return 'Hệ điều hành không cung cấp dữ liệu nhiệt cho ứng dụng trên máy này.';
    return 'Số liệu nhiệt: ${parts.join('; ')}. Nếu máy nóng: tháo ốp, ngừng sạc khi chơi game, '
        'giảm độ sáng và để máy nơi thoáng mát.';
  }

  static String? _explain(String q) {
    if (q.contains('ram')) {
      return 'RAM là bộ nhớ tạm của máy, giúp ứng dụng đang mở chạy nhanh. Nhiều RAM giúp giữ được '
          'nhiều ứng dụng cùng lúc. RAM khác với bộ nhớ lưu trữ (nơi chứa ảnh, ứng dụng, tệp).';
    }
    if (q.contains('cpu')) {
      return 'CPU là bộ xử lý trung tâm, thực hiện các phép tính. CPU tải cao kéo dài sẽ làm máy nóng '
          'và có thể bị giảm xung nhịp (thermal throttling), gây giật lag.';
    }
    if (q.contains('thermal') || q.contains('nhiệt')) {
      return 'Thermal throttling là khi máy tự giảm tốc độ để tránh quá nhiệt. Bạn sẽ thấy máy chậm '
          'hơn khi nóng, thường lúc chơi game hoặc vừa sạc vừa dùng nặng.';
    }
    if (q.contains('lưu trữ') || q.contains('storage')) {
      return 'Bộ nhớ lưu trữ là nơi giữ dữ liệu lâu dài (ứng dụng, ảnh, tệp). Khi gần đầy, việc ghi '
          'dữ liệu chậm đi và hệ thống có ít chỗ làm việc hơn.';
    }
    if (q.contains('pin')) {
      return 'Pin hao mòn theo số chu kỳ sạc. Nhiệt độ cao và để pin cạn/đầy kéo dài làm pin xuống cấp nhanh hơn.';
    }
    return null;
  }
}
