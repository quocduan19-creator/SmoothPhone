import 'dart:async';
import 'dart:convert';
import 'dart:io';

import '../config/product_catalog.dart';
import '../models/membership.dart';
import 'billing_gateway.dart';

enum VerifyOutcome { active, cancelled, expired, pending, invalid, unverified }

class VerificationResult {
  const VerificationResult(
    this.outcome, {
    this.expiresAt,
    this.autoRenewing,
    this.level = VerificationLevel.none,
    this.message,
  });

  final VerifyOutcome outcome;
  final DateTime? expiresAt;
  final bool? autoRenewing;
  final VerificationLevel level;
  final String? message;
}

/// Xác minh một giao dịch trước khi mở khóa quyền lợi.
abstract class PurchaseVerifier {
  Future<VerificationResult> verify(StorePurchase purchase, ProductSpec spec, String platform);
}

/// Chọn bộ xác minh theo cấu hình: có VERIFY_ENDPOINT thì dùng máy chủ, không thì dùng bản chỉ-cửa-hàng.
PurchaseVerifier createVerifier() {
  const endpoint = ProductCatalog.verifyEndpoint;
  if (endpoint.isNotEmpty) return ServerPurchaseVerifier(endpoint);
  return const ClientOnlyVerifier();
}

/// Bộ xác minh khi CHƯA có máy chủ. Đây là mức bảo vệ yếu hơn máy chủ, nhưng không tin dữ liệu
/// lưu trên máy: quyền luôn được dựng lại từ cửa hàng mỗi lần mở ứng dụng.
///
/// - Android: giao dịch do Google Play trả về (kể cả khi khôi phục) là giao dịch đang sở hữu → coi là còn hiệu lực.
///   Không biết ngày hết hạn chính xác (cần máy chủ gọi Google Play Developer API).
/// - iOS: chỉ tin sự kiện MUA vừa xảy ra, và sản phẩm mua một lần. Giao dịch "khôi phục" của thuê bao
///   KHÔNG thể biết đã hết hạn chưa nếu thiếu máy chủ, nên không mở khóa (tránh cấp quyền nhầm).
class ClientOnlyVerifier implements PurchaseVerifier {
  const ClientOnlyVerifier();

  @override
  Future<VerificationResult> verify(StorePurchase purchase, ProductSpec spec, String platform) async {
    final isLifetime = spec.period == BillingPeriod.lifetime;

    if (platform == 'android') {
      final renewing = isLifetime ? null : purchase.androidAutoRenewing;
      return VerificationResult(
        renewing == false ? VerifyOutcome.cancelled : VerifyOutcome.active,
        autoRenewing: renewing,
        level: VerificationLevel.storeActive,
      );
    }

    if (platform == 'ios') {
      if (purchase.status == StorePurchaseStatus.purchased) {
        return const VerificationResult(
          VerifyOutcome.active,
          level: VerificationLevel.storeEvent,
        );
      }
      if (isLifetime) {
        return const VerificationResult(
          VerifyOutcome.active,
          level: VerificationLevel.storeEvent,
        );
      }
      return const VerificationResult(
        VerifyOutcome.unverified,
        message: 'Giao dịch thuê bao được khôi phục trên iOS cần máy chủ xác minh để biết còn hạn hay không. '
            'Chưa cấu hình máy chủ nên quyền lợi chưa được mở khóa.',
      );
    }

    return const VerificationResult(
      VerifyOutcome.unverified,
      message: 'Nền tảng này không hỗ trợ thanh toán trong ứng dụng.',
    );
  }
}

/// Gửi dữ liệu giao dịch tới máy chủ CỦA BẠN để xác minh với Google Play / App Store.
/// Máy chủ giữ khóa bí mật; ứng dụng không chứa khóa nào. Hợp đồng JSON xem docs/PREMIUM_SETUP.md.
class ServerPurchaseVerifier implements PurchaseVerifier {
  ServerPurchaseVerifier(this.endpoint, {this.timeout = const Duration(seconds: 15)});

  final String endpoint;
  final Duration timeout;

  @override
  Future<VerificationResult> verify(StorePurchase purchase, ProductSpec spec, String platform) async {
    if (!endpoint.startsWith('https://')) {
      return const VerificationResult(
        VerifyOutcome.unverified,
        message: 'VERIFY_ENDPOINT phải là địa chỉ https://.',
      );
    }

    final client = HttpClient()..connectionTimeout = timeout;
    try {
      final request = await client.postUrl(Uri.parse(endpoint)).timeout(timeout);
      request.headers.contentType = ContentType.json;
      request.add(utf8.encode(jsonEncode({
        'platform': platform,
        'productId': purchase.productId,
        'purchaseId': purchase.purchaseId,
        'source': purchase.verificationSource,
        'serverVerificationData': purchase.serverVerificationData,
        'localVerificationData': purchase.localVerificationData,
        'packageName': ProductCatalog.androidPackage,
      })));
      final response = await request.close().timeout(timeout);
      final body = await response.transform(utf8.decoder).join().timeout(timeout);

      if (response.statusCode != 200) {
        return VerificationResult(
          VerifyOutcome.unverified,
          message: 'Máy chủ xác minh trả về mã ${response.statusCode}.',
        );
      }

      final json = jsonDecode(body);
      if (json is! Map<String, dynamic>) {
        return const VerificationResult(
          VerifyOutcome.unverified,
          message: 'Phản hồi của máy chủ xác minh không đúng định dạng.',
        );
      }
      if (json['valid'] != true) {
        return const VerificationResult(VerifyOutcome.invalid);
      }

      final expires = json['expiresAt'] is String ? DateTime.tryParse(json['expiresAt'] as String) : null;
      final renew = json['autoRenew'] is bool ? json['autoRenew'] as bool : null;
      final outcome = switch (json['state']) {
        'active' => VerifyOutcome.active,
        'cancelled' => VerifyOutcome.cancelled,
        'expired' => VerifyOutcome.expired,
        'pending' => VerifyOutcome.pending,
        _ => VerifyOutcome.invalid,
      };
      return VerificationResult(
        outcome,
        expiresAt: expires?.toLocal(),
        autoRenewing: renew,
        level: VerificationLevel.server,
      );
    } on TimeoutException {
      return const VerificationResult(
        VerifyOutcome.unverified,
        message: 'Máy chủ xác minh không phản hồi. Giao dịch sẽ được thử lại lần mở ứng dụng sau.',
      );
    } catch (e) {
      return VerificationResult(
        VerifyOutcome.unverified,
        message: 'Không kết nối được máy chủ xác minh: $e',
      );
    } finally {
      client.close(force: true);
    }
  }
}
