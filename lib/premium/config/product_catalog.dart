import '../models/membership.dart';

/// Một sản phẩm bán trên cửa hàng. [id] phải TRÙNG với Product ID bạn tạo trên
/// Google Play Console và App Store Connect.
class ProductSpec {
  const ProductSpec({
    required this.id,
    required this.tier,
    required this.period,
  });

  final String id;
  final PlanTier tier;
  final BillingPeriod period;

  bool get isSubscription => period != BillingPeriod.lifetime;

  String get displayName => '${tier.label} ${period.label}';
}

/// CẤU HÌNH SẢN PHẨM TẬP TRUNG. Chỉ cần sửa file này (hoặc truyền --dart-define
/// khi build) để đổi Product ID, bật/tắt gói, đổi gói được đề xuất.
///
/// Giá KHÔNG nằm ở đây: ứng dụng luôn lấy giá thật từ Google Play / App Store.
/// Chưa tạo sản phẩm trên cửa hàng thì giao diện hiển thị "chưa có giá", không bịa giá.
class ProductCatalog {
  const ProductCatalog._();

  /// Application ID của Android, dùng cho liên kết quản lý thuê bao của Google Play.
  static const String androidPackage = 'com.smoothphone.ai';

  /// Gói hiện nhãn BEST VALUE trên màn hình nâng cấp.
  static const PlanTier recommendedTier = PlanTier.premium;

  /// Tạo mỗi chu kỳ thành MỘT sản phẩm đăng ký riêng (mỗi sản phẩm có một base plan),
  /// đây là cách đơn giản nhất để plugin in_app_purchase hoạt động ổn định.
  static const premiumMonthly = ProductSpec(
    id: String.fromEnvironment('IAP_PREMIUM_MONTHLY', defaultValue: 'smoothphone_premium_monthly'),
    tier: PlanTier.premium,
    period: BillingPeriod.monthly,
  );
  static const premiumYearly = ProductSpec(
    id: String.fromEnvironment('IAP_PREMIUM_YEARLY', defaultValue: 'smoothphone_premium_yearly'),
    tier: PlanTier.premium,
    period: BillingPeriod.yearly,
  );
  static const proMonthly = ProductSpec(
    id: String.fromEnvironment('IAP_PRO_MONTHLY', defaultValue: 'smoothphone_pro_monthly'),
    tier: PlanTier.pro,
    period: BillingPeriod.monthly,
  );
  static const proYearly = ProductSpec(
    id: String.fromEnvironment('IAP_PRO_YEARLY', defaultValue: 'smoothphone_pro_yearly'),
    tier: PlanTier.pro,
    period: BillingPeriod.yearly,
  );

  /// Mua một lần (non-consumable / "one-time product"), mở khóa Pro vĩnh viễn.
  /// Nếu bạn không bán gói này, xóa nó khỏi [all]; hoặc cứ để, nếu không tìm thấy
  /// trên cửa hàng thì giao diện sẽ báo "chưa có".
  static const proLifetime = ProductSpec(
    id: String.fromEnvironment('IAP_PRO_LIFETIME', defaultValue: 'smoothphone_pro_lifetime'),
    tier: PlanTier.pro,
    period: BillingPeriod.lifetime,
  );

  static const List<ProductSpec> all = [
    premiumMonthly,
    premiumYearly,
    proMonthly,
    proYearly,
    proLifetime,
  ];

  static Set<String> get ids => all.map((p) => p.id).toSet();

  static ProductSpec? byId(String id) {
    for (final p in all) {
      if (p.id == id) return p;
    }
    return null;
  }

  static ProductSpec? find(PlanTier tier, BillingPeriod period) {
    for (final p in all) {
      if (p.tier == tier && p.period == period) return p;
    }
    return null;
  }

  static List<BillingPeriod> get periods {
    final set = <BillingPeriod>{};
    for (final p in all) {
      set.add(p.period);
    }
    return BillingPeriod.values.where(set.contains).toList();
  }

  // ---- Liên kết pháp lý và máy chủ xác minh (truyền bằng --dart-define, không đặt khóa bí mật ở đây) ----

  static const String termsUrl = String.fromEnvironment('TERMS_URL');
  static const String privacyUrl = String.fromEnvironment('PRIVACY_URL');

  /// URL HTTPS của máy chủ xác minh giao dịch của riêng bạn (tùy chọn). Xem docs/PREMIUM_SETUP.md.
  static const String verifyEndpoint = String.fromEnvironment('VERIFY_ENDPOINT');
}

/// Giới hạn của gói Free (có thể chỉnh).
class FreeLimits {
  const FreeLimits._();

  /// Số câu hỏi trợ lý mỗi ngày.
  static const int assistantQuestionsPerDay = 5;

  /// Số lần kiểm tra gần nhất được xem trong lịch sử.
  static const int historyEntries = 3;
}
