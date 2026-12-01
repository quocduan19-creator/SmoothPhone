import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../state/device_controller.dart';
import '../widgets/common.dart';
import '../widgets/metric_chart.dart';

class BatteryScreen extends StatelessWidget {
  const BatteryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<DeviceController>();
    final s = c.snapshot;
    final isIOS = s?.isIOS == true;

    String yesNo(bool? v) => v == null ? 'Không khả dụng' : (v ? 'Có' : 'Không');

    Widget row(String k, String v) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Expanded(child: Text(k, style: const TextStyle(color: AppColors.textSecondary))),
              Text(v, style: const TextStyle(fontWeight: FontWeight.w700)),
            ],
          ),
        );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const Text('Chăm sóc pin', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SectionTitle('Thông tin từ hệ điều hành'),
        GlassCard(
          child: s == null
              ? const UnavailableNote('Đang chờ dữ liệu từ thiết bị…')
              : Column(
                  children: [
                    Row(
                      children: [
                        RingGauge(
                          fraction: s.batteryLevel == null ? null : s.batteryLevel! / 100,
                          label: 'Pin',
                          color: (s.batteryLevel ?? 100) <= 15 ? AppColors.danger : AppColors.emerald,
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            children: [
                              row('Đang sạc', yesNo(s.batteryCharging)),
                              row('Tiết kiệm pin', yesNo(s.lowPowerMode)),
                              row('Nhiệt độ pin',
                                  s.batteryTemperatureC == null ? 'Không khả dụng' : '${s.batteryTemperatureC!.toStringAsFixed(1)}°C'),
                              row('Tình trạng', s.batteryHealth ?? 'Không khả dụng'),
                              row('Trạng thái nhiệt', s.thermalState ?? 'Không khả dụng'),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (isIOS) ...[
                      const SizedBox(height: 12),
                      const UnavailableNote(
                        'iOS không cho ứng dụng đọc nhiệt độ pin, tình trạng pin hay chu kỳ sạc. '
                        'Xem Cài đặt > Pin > Tình trạng pin.',
                      ),
                    ],
                  ],
                ),
        ),
        if (c.tempHistory.length >= 2) ...[
          const SectionTitle('Nhiệt độ pin theo thời gian'),
          GlassCard(
            child: MetricChart(points: c.tempHistory, maxY: 60, unit: '°', color: AppColors.warning),
          ),
        ],
        const SectionTitle('Đề xuất tiết kiệm pin'),
        ..._tips.map((t) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.eco_outlined, color: AppColors.emerald, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(t, style: const TextStyle(height: 1.4))),
                  ],
                ),
              ),
            )),
        const SizedBox(height: 4),
        OutlinedButton.icon(
          icon: const Icon(Icons.settings_outlined),
          label: Text(isIOS ? 'Mở cài đặt ứng dụng' : 'Mở cài đặt tiết kiệm pin'),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final ok = await c.openSettings(isIOS ? 'app' : 'battery');
            if (!ok) {
              messenger.showSnackBar(const SnackBar(content: Text('Không mở được cài đặt. Hãy vào Cài đặt > Pin.')));
            }
          },
        ),
      ],
    );
  }

  static const _tips = [
    'Giảm độ sáng màn hình hoặc bật độ sáng tự động; màn hình là phần tiêu thụ pin lớn nhất.',
    'Bật chế độ tiết kiệm pin khi pin thấp (sẽ giảm hiệu năng CPU).',
    'Hạn chế làm mới ứng dụng nền cho các ứng dụng ít dùng.',
    'Tránh để máy nóng khi sạc; tháo ốp lưng nếu thấy ấm.',
    'Giữ mức pin khoảng 20–80% để kéo dài tuổi thọ pin về lâu dài.',
  ];
}
