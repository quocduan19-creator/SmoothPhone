/// Các hạng thành viên. [rank] dùng để so sánh quyền: pro > premium > free.
enum PlanTier {
  free,
  premium,
  pro;

  int get rank => index;

  String get label => switch (this) {
        PlanTier.free => 'Free',
        PlanTier.premium => 'Premium',
        PlanTier.pro => 'Pro',
      };
}

enum BillingPeriod {
  monthly,
  yearly,
  lifetime;

  String get label => switch (this) {
        BillingPeriod.monthly => 'Monthly',
        BillingPeriod.yearly => 'Yearly',
        BillingPeriod.lifetime => 'Lifetime',
      };

  /// Cụm từ ghép sau giá, ví dụ "mỗi tháng".
  String get cycleText => switch (this) {
        BillingPeriod.monthly => 'mỗi tháng',
        BillingPeriod.yearly => 'mỗi năm',
        BillingPeriod.lifetime => 'thanh toán một lần',
      };
}

/// Trạng thái thuê bao theo yêu cầu: Free, Premium Active, Pro Active,
/// Subscription Expired, Payment Pending, Subscription Cancelled.
enum MembershipStatus {
  free,
  premiumActive,
  proActive,
  expired,
  paymentPending,
  cancelled;

  String get label => switch (this) {
        MembershipStatus.free => 'Free',
        MembershipStatus.premiumActive => 'Premium Active',
        MembershipStatus.proActive => 'Pro Active',
        MembershipStatus.expired => 'Subscription Expired',
        MembershipStatus.paymentPending => 'Payment Pending',
        MembershipStatus.cancelled => 'Subscription Cancelled',
      };

  String get description => switch (this) {
        MembershipStatus.free => 'Đang dùng gói miễn phí.',
        MembershipStatus.premiumActive => 'Thuê bao Premium đang hoạt động.',
        MembershipStatus.proActive => 'Thuê bao Pro đang hoạt động.',
        MembershipStatus.expired => 'Thuê bao đã hết hạn, tài khoản đã trở về Free.',
        MembershipStatus.paymentPending => 'Giao dịch đang chờ cửa hàng xử lý, chưa mở khóa quyền lợi.',
        MembershipStatus.cancelled =>
          'Đã hủy gia hạn. Quyền lợi vẫn dùng được đến hết chu kỳ đã trả tiền.',
      };
}

/// Mức độ tin cậy của việc xác minh giao dịch.
enum VerificationLevel {
  /// Chưa xác minh được.
  none,

  /// Chỉ dựa vào sự kiện mua vừa xảy ra trong phiên này (iOS, không có máy chủ).
  storeEvent,

  /// Cửa hàng báo giao dịch đang còn hiệu lực (Android: danh sách giao dịch đang sở hữu).
  storeActive,

  /// Máy chủ riêng của bạn đã xác minh với Google/Apple.
  server;

  String get label => switch (this) {
        VerificationLevel.none => 'Chưa xác minh',
        VerificationLevel.storeEvent => 'Theo sự kiện mua của cửa hàng (chưa qua máy chủ)',
        VerificationLevel.storeActive => 'Theo danh sách giao dịch của cửa hàng (chưa qua máy chủ)',
        VerificationLevel.server => 'Đã xác minh bởi máy chủ',
      };
}

/// Ảnh chụp trạng thái thành viên tại một thời điểm. Không bao giờ lưu xuống máy
/// để quyết định quyền: mỗi lần mở ứng dụng trạng thái được dựng lại từ cửa hàng.
class Membership {
  const Membership({
    required this.tier,
    required this.status,
    this.productId,
    this.period,
    this.purchasedAt,
    this.expiresAt,
    this.autoRenewing,
    this.verification = VerificationLevel.none,
    this.note,
  });

  const Membership.free({this.note})
      : tier = PlanTier.free,
        status = MembershipStatus.free,
        productId = null,
        period = null,
        purchasedAt = null,
        expiresAt = null,
        autoRenewing = null,
        verification = VerificationLevel.none;

  final PlanTier tier;
  final MembershipStatus status;
  final String? productId;
  final BillingPeriod? period;
  final DateTime? purchasedAt;
  final DateTime? expiresAt;
  final bool? autoRenewing;
  final VerificationLevel verification;
  final String? note;

  /// Hạng thực sự được hưởng quyền lợi tại thời điểm [now].
  PlanTier effectiveTier(DateTime now) {
    switch (status) {
      case MembershipStatus.premiumActive:
      case MembershipStatus.proActive:
      case MembershipStatus.cancelled:
        final end = expiresAt;
        if (end != null && !end.isAfter(now)) return PlanTier.free;
        return tier;
      case MembershipStatus.free:
      case MembershipStatus.expired:
      case MembershipStatus.paymentPending:
        return PlanTier.free;
    }
  }
}
