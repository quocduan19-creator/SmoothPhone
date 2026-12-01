import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/device_snapshot.dart';
import '../state/device_controller.dart';
import '../widgets/common.dart';
import 'gaming_screen.dart';
import 'smart_boost_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<DeviceController>();
    final s = c.snapshot;

    if (s == null) {
      return Center(
        child: c.error == null
            ? const CircularProgressIndicator(color: AppColors.emerald)
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: AppColors.danger, size: 40),
                    const SizedBox(height: 12),
                    Text(c.error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: c.refresh, child: const Text('Thử lại')),
                  ],
                ),
              ),
      );
    }

    final status = switch (c.overall) {
      Severity.info => ('Ổn định', 'Không phát hiện vấn đề từ số liệu hiện tại.'),
      Severity.warning => ('Có thể cải thiện', 'Có một vài yếu tố có thể gây chậm máy.'),
      Severity.critical => ('Cần chú ý', 'Phát hiện vấn đề ảnh hưởng đến hiệu năng.'),
    };

    return RefreshIndicator(
      color: AppColors.emerald,
      onRefresh: c.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          Text(s.deviceName, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
          const SizedBox(height: 2),
          Text('${s.osName} ${s.osVersion}', style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          GlassCard(
            glow: c.overall == Severity.info,
            child: Row(
              children: [
                Icon(severityIcon(c.overall), color: severityColor(c.overall), size: 34),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(status.$1, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: severityColor(c.overall))),
                      const SizedBox(height: 2),
                      Text(status.$2, style: const TextStyle(color: AppColors.textSecondary)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 58,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.emerald,
                foregroundColor: Colors.black,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              ),
              icon: const Icon(Icons.bolt, size: 26),
              label: const Text('Smart Boost', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SmartBoostScreen())),
            ),
          ),
          const SectionTitle('Số liệu thực tế'),
          GlassCard(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    RingGauge(fraction: s.ramUsedFraction, label: 'RAM'),
                    RingGauge(fraction: s.storageUsedFraction, label: 'Lưu trữ'),
                    RingGauge(
                      fraction: s.batteryLevel == null ? null : s.batteryLevel! / 100,
                      label: 'Pin',
                      color: (s.batteryLevel ?? 100) <= 15 ? AppColors.danger : AppColors.emerald,
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _line('RAM', s.ramTotalBytes == null
                    ? 'Không khả dụng'
                    : s.ramAvailableBytes == null
                        ? 'Tổng ${formatBytes(s.ramTotalBytes)} (iOS không cho biết RAM trống)'
                        : '${formatBytes(s.ramUsedBytes)} / ${formatBytes(s.ramTotalBytes)}'),
                _line('Lưu trữ', s.storageTotalBytes == null
                    ? 'Không khả dụng'
                    : '${formatBytes(s.storageUsedBytes)} / ${formatBytes(s.storageTotalBytes)}'),
                _line('Pin', s.batteryLevel == null
                    ? 'Không khả dụng'
                    : '${s.batteryLevel}%${s.batteryCharging == true ? ' • đang sạc' : ''}'),
              ],
            ),
          ),
          SectionTitle('Cảnh báo hiệu suất (${c.findings.where((f) => f.severity != Severity.info).length})'),
          if (c.findings.isEmpty)
            const GlassCard(child: Text('Không có cảnh báo nào.', style: TextStyle(color: AppColors.textSecondary)))
          else
            ...c.findings.map(FindingTile.new),
          const SectionTitle('Chế độ chơi game'),
          GestureDetector(
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GamingScreen())),
            child: const GlassCard(
              child: Row(
                children: [
                  Icon(Icons.sports_esports, color: AppColors.emeraldBright, size: 30),
                  SizedBox(width: 14),
                  Expanded(
                    child: Text('Gaming Assistant: hướng dẫn cài đặt đồ họa, giảm nhiệt, theo dõi nhiệt độ.',
                        style: TextStyle(height: 1.35)),
                  ),
                  Icon(Icons.chevron_right, color: AppColors.textSecondary),
                ],
              ),
            ),
          ),
          if (c.error != null) ...[
            const SizedBox(height: 12),
            UnavailableNote('Lần đọc gần nhất gặp lỗi: ${c.error}'),
          ],
        ],
      ),
    );
  }

  static Widget _line(String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(
          children: [
            SizedBox(width: 64, child: Text(k, style: const TextStyle(color: AppColors.textSecondary))),
            Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
      );
}
