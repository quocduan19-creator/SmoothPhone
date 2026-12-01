String formatBytes(int? bytes, {String fallback = 'Không khả dụng'}) {
  if (bytes == null) return fallback;
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  var value = bytes.toDouble();
  var i = 0;
  while (value >= 1024 && i < units.length - 1) {
    value /= 1024;
    i++;
  }
  final digits = value >= 100 || i == 0 ? 0 : (value >= 10 ? 1 : 2);
  return '${value.toStringAsFixed(digits)} ${units[i]}';
}

String formatPercent(double? fraction, {String fallback = '—'}) {
  if (fraction == null) return fallback;
  return '${(fraction * 100).round()}%';
}
