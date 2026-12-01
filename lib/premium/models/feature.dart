import '../config/product_catalog.dart';
import 'membership.dart';

/// Mọi tính năng bị khóa theo gói. Tính năng miễn phí hiện có KHÔNG nằm ở đây
/// nên không bao giờ bị khóa.
enum Feature {
  // ---- Premium ----
  deepAnalysis(PlanTier.premium, 'Phân tích thiết bị chuyên sâu'),
  personalizedTips(PlanTier.premium, 'Đề xuất tối ưu cá nhân hóa'),
  unlimitedHistory(PlanTier.premium, 'Lịch sử phân tích không giới hạn'),
  detailedReport(PlanTier.premium, 'Báo cáo tình trạng thiết bị chi tiết'),
  alertHistory(PlanTier.premium, 'Lịch sử cảnh báo bất thường'),
  unlimitedAssistant(PlanTier.premium, 'Trợ lý không giới hạn lượt hỏi'),
  adFree(PlanTier.premium, 'Không quảng cáo'),

  // ---- Pro ----
  proAssistant(PlanTier.pro, 'Trợ lý phân tích sâu và giải thích chỉ số'),
  optimizationPlan(PlanTier.pro, 'Kế hoạch tối ưu hóa cá nhân hóa'),
  longTermHistory(PlanTier.pro, 'Theo dõi lịch sử hiệu suất dài hạn'),
  compareChecks(PlanTier.pro, 'So sánh các lần kiểm tra'),
  advancedHealthReport(PlanTier.pro, 'Báo cáo sức khỏe thiết bị nâng cao'),
  batterySavingPlan(PlanTier.pro, 'Đề xuất tiết kiệm pin'),
  memoryUsageAnalysis(PlanTier.pro, 'Phân tích mức sử dụng bộ nhớ');

  const Feature(this.requiredTier, this.title);

  final PlanTier requiredTier;
  final String title;
}

/// FEATURE ACCESS MANAGER: một nơi duy nhất trả lời "hạng này có được dùng tính năng kia không".
class FeatureAccess {
  const FeatureAccess(this.tier);

  final PlanTier tier;

  bool can(Feature feature) => tier.rank >= feature.requiredTier.rank;

  /// Số lần kiểm tra được xem trong lịch sử; null = không giới hạn.
  int? get historyViewLimit => can(Feature.unlimitedHistory) ? null : FreeLimits.historyEntries;

  /// Số câu hỏi trợ lý mỗi ngày; null = không giới hạn.
  int? get assistantDailyLimit => can(Feature.unlimitedAssistant) ? null : FreeLimits.assistantQuestionsPerDay;

  /// Ứng dụng hiện chưa tích hợp SDK quảng cáo; cờ này chỉ để dùng khi bạn tích hợp sau.
  bool get showsAds => !can(Feature.adFree);

  List<Feature> get unlocked => Feature.values.where(can).toList();
}

/// Một dòng của bảng so sánh các gói. Giá trị: bool (có/không) hoặc String (mô tả giới hạn).
class ComparisonRow {
  const ComparisonRow(this.label, this.free, this.premium, this.pro);

  final String label;
  final Object free;
  final Object premium;
  final Object pro;

  Object valueFor(PlanTier tier) => switch (tier) {
        PlanTier.free => free,
        PlanTier.premium => premium,
        PlanTier.pro => pro,
      };
}

class PlanComparison {
  const PlanComparison._();

  static const List<ComparisonRow> rows = [
    ComparisonRow('Thông tin cơ bản của thiết bị', true, true, true),
    ComparisonRow('Theo dõi RAM và dung lượng lưu trữ', true, true, true),
    ComparisonRow('Tình trạng pin cơ bản', true, true, true),
    ComparisonRow('Nhiệt độ (nếu hệ điều hành cho phép)', true, true, true),
    ComparisonRow('Phân tích hiệu suất cơ bản (Smart Boost)', true, true, true),
    ComparisonRow('Trợ lý AI', '5 lượt/ngày', 'Không giới hạn', 'Không giới hạn + phân tích sâu'),
    ComparisonRow('Phân tích sâu RAM, pin, lưu trữ, nhiệt', false, true, true),
    ComparisonRow('Đề xuất tối ưu cá nhân hóa', false, true, true),
    ComparisonRow('Lịch sử phân tích', '3 lần gần nhất', 'Không giới hạn', 'Không giới hạn'),
    ComparisonRow('Báo cáo tình trạng chi tiết', false, true, true),
    ComparisonRow('Lịch sử cảnh báo bất thường', false, true, true),
    ComparisonRow('Kế hoạch tối ưu hóa cá nhân hóa', false, false, true),
    ComparisonRow('Lịch sử hiệu suất dài hạn (biểu đồ)', false, false, true),
    ComparisonRow('So sánh các lần kiểm tra', false, false, true),
    ComparisonRow('Báo cáo sức khỏe nâng cao', false, false, true),
    ComparisonRow('Đề xuất tiết kiệm pin', false, false, true),
    ComparisonRow('Phân tích mức sử dụng bộ nhớ', false, false, true),
  ];
}
