import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../state/device_controller.dart';
import '../widgets/common.dart';

/// Storage analysis + guidance. Never deletes user files.
class StorageScreen extends StatelessWidget {
  const StorageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final c = context.watch<DeviceController>();
    final s = c.snapshot;
    final isIOS = s?.isIOS == true;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const Text('Dọn dẹp lưu trữ', style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        const Text('Ứng dụng chỉ phân tích và hướng dẫn. Không tự xóa dữ liệu của bạn.',
            style: TextStyle(color: AppColors.textSecondary)),
        const SectionTitle('Dung lượng'),
        GlassCard(
          child: s?.storageTotalBytes == null
              ? const UnavailableNote('Thiết bị không cung cấp thông tin dung lượng.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        RingGauge(
                          fraction: s!.storageUsedFraction,
                          label: 'Đã dùng',
                          color: (s.storageUsedFraction ?? 0) >= 0.9 ? AppColors.danger : AppColors.emerald,
                        ),
                        const SizedBox(width: 20),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Trống: ${formatBytes(s.storageFreeBytes)}',
                                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 4),
                              Text('Đã dùng: ${formatBytes(s.storageUsedBytes)}'),
                              Text('Tổng: ${formatBytes(s.storageTotalBytes)}',
                                  style: const TextStyle(color: AppColors.textSecondary)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
        ),
        const SectionTitle('Phân loại dữ liệu'),
        GlassCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Cache của SmoothPhone AI: ${formatBytes(s?.appCacheBytes)}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              const SizedBox(height: 10),
              const UnavailableNote(
                'Phân loại ảnh, video, tệp tải xuống, dữ liệu từng ứng dụng cần quyền truy cập '
                'bộ nhớ/thư viện ảnh. Bản MVP không xin các quyền này nên không hiển thị phần đó, '
                'và không dùng số liệu giả để thay thế.',
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.cleaning_services_outlined),
                label: const Text('Xóa cache của ứng dụng này'),
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  final freed = await c.clearOwnCache();
                  messenger.showSnackBar(SnackBar(
                    content: Text(freed == null ? 'Nền tảng không hỗ trợ thao tác này.' : 'Đã xóa ${formatBytes(freed)} cache.'),
                  ));
                },
              ),
            ],
          ),
        ),
        const SectionTitle('Hướng dẫn giải phóng dung lượng'),
        ..._steps(isIOS).map((t) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: GlassCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.check_circle_outline, color: AppColors.emerald, size: 20),
                    const SizedBox(width: 10),
                    Expanded(child: Text(t, style: const TextStyle(height: 1.4))),
                  ],
                ),
              ),
            )),
        const SizedBox(height: 4),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: AppColors.emerald, foregroundColor: Colors.black),
          icon: const Icon(Icons.settings_outlined),
          label: Text(isIOS ? 'Mở cài đặt ứng dụng' : 'Mở cài đặt Lưu trữ của hệ thống'),
          onPressed: () async {
            final messenger = ScaffoldMessenger.of(context);
            final ok = await c.openSettings(isIOS ? 'app' : 'storage');
            if (!ok) {
              messenger.showSnackBar(SnackBar(
                content: Text(isIOS
                    ? 'Hãy mở Cài đặt > Cài đặt chung > Dung lượng iPhone.'
                    : 'Không mở được trang cài đặt. Hãy vào Cài đặt > Lưu trữ.'),
              ));
            }
          },
        ),
      ],
    );
  }

  static List<String> _steps(bool ios) => ios
      ? const [
          'Vào Cài đặt > Cài đặt chung > Dung lượng iPhone để xem ứng dụng nào chiếm nhiều chỗ nhất.',
          'Bật "Gỡ ứng dụng không dùng" để iOS tự gỡ ứng dụng ít dùng nhưng giữ lại dữ liệu.',
          'Xem "Đã xóa gần đây" trong Ảnh và xóa vĩnh viễn nếu chắc chắn không cần.',
          'Xóa tệp tải xuống và video lớn trong ứng dụng Tệp.',
        ]
      : const [
          'Mở Cài đặt > Lưu trữ để xem dung lượng theo từng loại và từng ứng dụng.',
          'Gỡ các ứng dụng bạn không còn dùng.',
          'Xóa ảnh/video trùng hoặc sao lưu lên đám mây rồi xóa bản trên máy.',
          'Dọn thư mục Tải xuống và tệp đã nhận qua ứng dụng nhắn tin.',
          'Xóa cache của từng ứng dụng lớn trong Cài đặt > Ứng dụng nếu thấy cache quá nặng.',
        ];
}
