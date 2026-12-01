import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/device_snapshot.dart';
import '../services/analyzer.dart';
import '../state/device_controller.dart';
import '../widgets/common.dart';

enum _Phase { idle, analyzing, result }

/// Smart Boost: measures, explains and guides. It never claims to free RAM and
/// never closes other apps. The only action it performs itself is clearing this
/// app's own cache; every before/after number is a real re-measurement.
class SmartBoostScreen extends StatefulWidget {
  const SmartBoostScreen({super.key});

  @override
  State<SmartBoostScreen> createState() => _SmartBoostScreenState();
}

class _SmartBoostScreenState extends State<SmartBoostScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _spin =
      AnimationController(vsync: this, duration: const Duration(seconds: 2))..repeat();

  _Phase _phase = _Phase.idle;
  DeviceSnapshot? _before;
  DeviceSnapshot? _after;
  List<Finding> _findings = const [];
  int? _freedBytes;
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _analyze() async {
    final c = context.read<DeviceController>();
    setState(() {
      _phase = _Phase.analyzing;
      _error = null;
      _after = null;
      _freedBytes = null;
    });
    // Short minimum so the animation is visible; the data itself is a real read.
    await Future.wait([c.refresh(), Future<void>.delayed(const Duration(milliseconds: 1600))]);
    if (!mounted) return;
    final s = c.snapshot;
    setState(() {
      if (s == null) {
        _error = c.error ?? 'Không đọc được dữ liệu thiết bị.';
        _phase = _Phase.idle;
      } else {
        _before = s;
        _findings = Analyzer.analyze(s);
        _phase = _Phase.result;
      }
    });
  }

  Future<void> _clearCache() async {
    final c = context.read<DeviceController>();
    setState(() => _busy = true);
    final freed = await c.clearOwnCache();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _freedBytes = freed;
      _after = c.snapshot;
      if (freed == null) _error = 'Nền tảng này không hỗ trợ dọn cache từ ứng dụng.';
    });
  }

  Future<void> _remeasure() async {
    final c = context.read<DeviceController>();
    setState(() => _busy = true);
    await c.refresh();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _after = c.snapshot;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Smart Boost')),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: switch (_phase) {
          _Phase.idle => _idle(),
          _Phase.analyzing => _analyzing(),
          _Phase.result => _result(),
        },
      ),
    );
  }

  Widget _idle() => Center(
        key: const ValueKey('idle'),
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.bolt, size: 72, color: AppColors.emeraldBright),
              const SizedBox(height: 16),
              const Text('Phân tích hiệu suất', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text(
                'Đọc số liệu thật của máy, tìm yếu tố gây giật lag và đưa ra hướng dẫn. '
                'Ứng dụng không đóng ứng dụng khác và không giả lập việc giải phóng RAM.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, height: 1.4),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(_error!, style: const TextStyle(color: AppColors.danger), textAlign: TextAlign.center),
              ],
              const SizedBox(height: 24),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.emerald,
                  foregroundColor: Colors.black,
                  minimumSize: const Size(220, 52),
                ),
                onPressed: _analyze,
                child: const Text('Bắt đầu phân tích', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ],
          ),
        ),
      );

  Widget _analyzing() => Center(
        key: const ValueKey('analyzing'),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            RotationTransition(
              turns: _spin,
              child: const Icon(Icons.radar, size: 96, color: AppColors.emeraldBright),
            ),
            const SizedBox(height: 20),
            const Text('Đang đọc số liệu thiết bị…', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ],
        ),
      );

  Widget _result() {
    final before = _before!;
    return ListView(
      key: const ValueKey('result'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        const SectionTitle('Kết quả phân tích'),
        if (_findings.isEmpty)
          const GlassCard(
            glow: true,
            child: Text('Không phát hiện yếu tố nào gây giật lag từ số liệu hiện tại. '
                'Nếu máy vẫn chậm, nguyên nhân có thể nằm ở một ứng dụng cụ thể hoặc phần cứng.'),
          )
        else
          ..._findings.map(FindingTile.new),
        const SectionTitle('Thao tác thực tế'),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Bộ nhớ đệm của SmoothPhone: ${formatBytes(before.appCacheBytes)}',
                  style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 4),
              const Text('Chỉ xóa cache của chính ứng dụng này, không đụng đến dữ liệu hay ứng dụng khác.',
                  style: TextStyle(color: AppColors.textSecondary, height: 1.35)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : _clearCache,
                      child: const Text('Dọn cache ứng dụng'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _busy ? null : _remeasure,
                      child: const Text('Đo lại sau khi làm theo'),
                    ),
                  ),
                ],
              ),
              if (_busy) ...[
                const SizedBox(height: 12),
                const LinearProgressIndicator(color: AppColors.emerald),
              ],
            ],
          ),
        ),
        if (_error != null) ...[
          const SizedBox(height: 10),
          UnavailableNote(_error!),
        ],
        if (_after != null) ...[
          const SectionTitle('Trước / Sau (đo lại thật)'),
          _compare(before, _after!),
        ],
      ],
    );
  }

  Widget _compare(DeviceSnapshot b, DeviceSnapshot a) {
    Widget row(String name, String before, String after) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(flex: 3, child: Text(name, style: const TextStyle(color: AppColors.textSecondary))),
              Expanded(flex: 3, child: Text(before)),
              const Icon(Icons.arrow_forward, size: 14, color: AppColors.textSecondary),
              Expanded(flex: 3, child: Text(after, textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w700))),
            ],
          ),
        );

    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row('Cache ứng dụng', formatBytes(b.appCacheBytes), formatBytes(a.appCacheBytes)),
          row('Bộ nhớ trống', formatBytes(b.storageFreeBytes), formatBytes(a.storageFreeBytes)),
          row('RAM khả dụng', formatBytes(b.ramAvailableBytes, fallback: 'N/A'), formatBytes(a.ramAvailableBytes, fallback: 'N/A')),
          if (_freedBytes != null) ...[
            const Divider(color: AppColors.border),
            Text('Đã xóa ${formatBytes(_freedBytes)} cache của ứng dụng này.'),
          ],
          const SizedBox(height: 8),
          const UnavailableNote(
            'RAM khả dụng do hệ điều hành tự quản lý và dao động liên tục. '
            'Thay đổi ở dòng RAM là biến động tự nhiên, không phải do ứng dụng giải phóng RAM.',
          ),
        ],
      ),
    );
  }
}
