import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../state/device_controller.dart';
import '../widgets/common.dart';
import '../widgets/metric_chart.dart';

class MonitorScreen extends StatelessWidget {
  const MonitorScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<DeviceController>();
    final s = c.snapshot;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const Text('Giám sát RAM & CPU', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Cập nhật mỗi ${DeviceController.pollInterval.inSeconds} giây, chỉ từ số liệu hệ điều hành cung cấp.',
            style: const TextStyle(color: AppColors.textSecondary)),
        const SectionTitle('RAM'),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (s?.ramTotalBytes == null)
                const UnavailableNote('Thiết bị không cung cấp thông tin RAM.')
              else if (s!.ramAvailableBytes == null)
                Text('Tổng RAM: ${formatBytes(s.ramTotalBytes)}', style: const TextStyle(fontWeight: FontWeight.w700))
              else
                Text('${formatBytes(s.ramUsedBytes)} đang dùng / ${formatBytes(s.ramTotalBytes)} '
                    '(trống ${formatBytes(s.ramAvailableBytes)})',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 12),
              if (s != null && s.ramAvailableBytes == null)
                const UnavailableNote(
                  'iOS không cho ứng dụng đọc lượng RAM đang dùng của toàn hệ thống, '
                  'nên không có biểu đồ RAM trên iPhone/iPad.',
                )
              else
                MetricChart(points: c.ramHistory, maxY: 100, unit: '%', emptyText: 'Đang thu thập dữ liệu…'),
            ],
          ),
        ),
        const SectionTitle('CPU'),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (s?.cpuCores != null) Text('${s!.cpuCores} nhân', style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              if (c.cpuHistory.isEmpty)
                UnavailableNote(
                  s?.isIOS == true
                      ? 'iOS không cho ứng dụng đọc mức sử dụng CPU của toàn hệ thống.'
                      : 'Từ Android 8, hệ thống chặn ứng dụng thường đọc mức dùng CPU toàn máy '
                          '(/proc/stat). Nếu máy của bạn chặn, mục này sẽ không có dữ liệu.',
                )
              else ...[
                Text('Hiện tại: ${c.cpuHistory.last.value.round()}%', style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 10),
                MetricChart(points: c.cpuHistory, maxY: 100, unit: '%', color: AppColors.emeraldBright),
              ],
            ],
          ),
        ),
        SectionTitle('Cảnh báo bất thường (${c.alerts.length})'),
        if (c.alerts.isEmpty)
          const GlassCard(child: Text('Chưa phát hiện mức sử dụng bất thường.', style: TextStyle(color: AppColors.textSecondary)))
        else ...[
          ...c.alerts.map(FindingTile.new),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(onPressed: c.clearAlerts, child: const Text('Xóa danh sách')),
          ),
        ],
      ],
    );
  }
}
