import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/device_snapshot.dart';
import '../state/device_controller.dart';
import '../widgets/common.dart';
import '../widgets/metric_chart.dart';

/// Gaming Assistant. Shows only what can be measured (thermal/battery/RAM
/// where the OS allows). It never claims to raise FPS, because FPS of other
/// apps cannot be measured from here.
class GamingScreen extends StatelessWidget {
  const GamingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<DeviceController>();
    final s = c.snapshot;
    final hot = (s?.batteryTemperatureC ?? 0) >= 40 || s?.thermalState == 'serious' || s?.thermalState == 'critical';

    return Scaffold(
      appBar: AppBar(title: const Text('Gaming Mode')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          GlassCard(
            glow: !hot,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(hot ? Icons.local_fire_department : Icons.sports_esports,
                        color: hot ? AppColors.danger : AppColors.emeraldBright, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s == null
                            ? 'Đang đọc dữ liệu…'
                            : hot
                                ? 'Máy đang nóng, nên nghỉ chơi'
                                : 'Điều kiện hiện tại phù hợp để chơi',
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                _stat('Nhiệt độ pin', s?.batteryTemperatureC == null ? 'Không khả dụng' : '${s!.batteryTemperatureC!.toStringAsFixed(1)}°C'),
                _stat('Trạng thái nhiệt', s?.thermalState ?? 'Không khả dụng'),
                _stat('Pin', s?.batteryLevel == null ? 'Không khả dụng' : '${s!.batteryLevel}%'),
                _stat('RAM đang dùng', s?.ramUsedFraction == null ? 'Không khả dụng' : '${(s!.ramUsedFraction! * 100).round()}%'),
              ],
            ),
          ),
          if (c.tempHistory.length >= 2) ...[
            const SectionTitle('Nhiệt độ trong phiên này'),
            GlassCard(child: MetricChart(points: c.tempHistory, maxY: 60, unit: '°', color: AppColors.warning)),
          ],
          const SectionTitle('Cài đặt đồ họa đề xuất'),
          GlassCard(child: Text(_graphicsAdvice(s), style: const TextStyle(height: 1.45))),
          const SectionTitle('Giảm nhiệt khi chơi'),
          ..._cooling.map((t) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GlassCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Icon(Icons.ac_unit, color: AppColors.emeraldBright, size: 20),
                      const SizedBox(width: 10),
                      Expanded(child: Text(t, style: const TextStyle(height: 1.4))),
                    ],
                  ),
                ),
              )),
          const SizedBox(height: 6),
          const UnavailableNote(
            'SmoothPhone AI không đo và không hứa tăng FPS. FPS của trò chơi khác không thể đo '
            'từ ứng dụng bên thứ ba; chỉ nhiệt độ, pin và RAM (nếu hệ điều hành cho phép) mới được hiển thị.',
          ),
        ],
      ),
    );
  }

  static Widget _stat(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            Expanded(child: Text(k, style: const TextStyle(color: AppColors.textSecondary))),
            Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );

  /// Advice derived from measured RAM only; falls back to general guidance.
  static String _graphicsAdvice(DeviceSnapshot? s) {
    final gb = s?.ramTotalBytes == null ? null : s!.ramTotalBytes! / (1024 * 1024 * 1024);
    final base = gb == null
        ? 'Không đọc được dung lượng RAM nên chưa thể gợi ý mức đồ họa theo máy. '
        : gb < 4
            ? 'Máy có khoảng ${gb.toStringAsFixed(1)} GB RAM: nên chọn đồ họa Thấp/Trung bình, '
                'hiệu ứng bóng và khử răng cưa tắt. '
            : gb < 8
                ? 'Máy có khoảng ${gb.toStringAsFixed(1)} GB RAM: đồ họa Trung bình/Cao thường ổn, '
                    'nên khóa khung hình ở mức máy giữ ổn định. '
                : 'Máy có khoảng ${gb.toStringAsFixed(1)} GB RAM: có thể thử đồ họa Cao, '
                    'nhưng hãy giảm nếu máy nóng. ';
    return '${base}Đây là gợi ý chung theo dung lượng RAM, không phải kết quả đo hiệu năng trò chơi. '
        'Nếu bị giật, giảm độ phân giải/đổ bóng trước, vì chúng tốn tài nguyên nhất.';
  }

  static const _cooling = [
    'Tháo ốp lưng khi chơi lâu.',
    'Không vừa sạc vừa chơi game nặng.',
    'Chơi ở nơi thoáng mát, tránh ánh nắng trực tiếp.',
    'Hạ độ sáng màn hình và giới hạn khung hình nếu trò chơi cho phép.',
    'Nghỉ vài phút khi máy ấm lên rõ rệt.',
  ];
}
