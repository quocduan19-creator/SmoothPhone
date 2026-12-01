/// One point on a time-series chart. Only created from real readings.
class MetricPoint {
  const MetricPoint(this.time, this.value);
  final DateTime time;
  final double value;
}
