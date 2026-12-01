/// Lớp trừu tượng giữa ứng dụng và cửa hàng. Mọi thứ phụ thuộc plugin in_app_purchase
/// nằm trong in_app_purchase_gateway.dart; phần còn lại (và các bài test) chỉ dùng các kiểu ở đây.
library;

enum StorePurchaseStatus { pending, purchased, restored, error, canceled }

class StorePurchase {
  const StorePurchase({
    required this.productId,
    required this.status,
    this.purchaseId,
    this.transactionDate,
    this.serverVerificationData = '',
    this.localVerificationData = '',
    this.verificationSource = '',
    this.androidAutoRenewing,
    this.errorMessage,
    this.needsCompletion = false,
    this.raw,
  });

  final String productId;
  final StorePurchaseStatus status;
  final String? purchaseId;

  /// Thời điểm giao dịch theo cửa hàng, nếu có.
  final DateTime? transactionDate;

  /// Dữ liệu để máy chủ của bạn xác minh với Google/Apple. Không chứa thông tin thẻ.
  final String serverVerificationData;
  final String localVerificationData;
  final String verificationSource;

  /// Chỉ Android: thuê bao còn tự gia hạn không. null = không biết.
  final bool? androidAutoRenewing;
  final String? errorMessage;

  /// Giao dịch cần được "hoàn tất" (Google Play: acknowledge) sau khi đã xác minh.
  final bool needsCompletion;

  /// Đối tượng gốc của plugin, dùng để hoàn tất giao dịch.
  final Object? raw;
}

class StoreProduct {
  const StoreProduct({
    required this.id,
    required this.title,
    required this.description,
    required this.price,
    required this.rawPrice,
    required this.currencyCode,
  });

  final String id;
  final String title;
  final String description;

  /// Chuỗi giá đã định dạng theo cửa hàng và quốc gia, ví dụ "99.000 ₫". LUÔN dùng chuỗi này để hiển thị.
  final String price;
  final double rawPrice;
  final String currencyCode;
}

class StoreProductsResult {
  const StoreProductsResult({
    required this.products,
    required this.notFoundIds,
    this.error,
  });

  final List<StoreProduct> products;
  final List<String> notFoundIds;
  final String? error;
}

abstract class BillingGateway {
  /// 'android', 'ios' hoặc 'other'.
  String get platform;

  Stream<List<StorePurchase>> get purchases;

  Future<bool> isAvailable();

  Future<StoreProductsResult> queryProducts(Set<String> ids);

  /// Mở màn hình thanh toán của cửa hàng. true = đã mở được.
  Future<bool> buy(String productId);

  /// Yêu cầu cửa hàng gửi lại các giao dịch của người dùng qua [purchases].
  Future<void> restore();

  Future<void> complete(StorePurchase purchase);
}
