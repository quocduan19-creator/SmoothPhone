import 'package:flutter_test/flutter_test.dart';
import 'package:smoothphone_ai/models/device_snapshot.dart';
import 'package:smoothphone_ai/services/analyzer.dart';
import 'package:smoothphone_ai/services/assistant_engine.dart';

DeviceSnapshot snap({
  int? ramTotal,
  int? ramAvail,
  bool? lowMemory,
  int? storageTotal,
  int? storageFree,
  double? temp,
  String? thermal,
  double? cpu,
  String os = 'Android',
}) =>
    DeviceSnapshot(
      timestamp: DateTime(2026),
      deviceName: 'Test',
      osName: os,
      osVersion: '14',
      ramTotalBytes: ramTotal,
      ramAvailableBytes: ramAvail,
      lowMemory: lowMemory,
      storageTotalBytes: storageTotal,
      storageFreeBytes: storageFree,
      batteryTemperatureC: temp,
      thermalState: thermal,
      cpuUsagePercent: cpu,
    );

void main() {
  group('Analyzer', () {
    test('no data => no findings (never invents problems)', () {
      expect(Analyzer.analyze(snap()), isEmpty);
    });

    test('critical RAM is detected from real numbers', () {
      final f = Analyzer.analyze(snap(ramTotal: 100, ramAvail: 4));
      expect(f.any((x) => x.id == 'ram_critical'), isTrue);
    });

    test('healthy device is reported as info/ok', () {
      final f = Analyzer.analyze(snap(
        ramTotal: 100, ramAvail: 60, storageTotal: 100, storageFree: 50, temp: 30,
      ));
      expect(Analyzer.overall(f), Severity.info);
    });

    test('hot battery and thermal throttling are critical', () {
      final f = Analyzer.analyze(snap(temp: 47, thermal: 'serious'));
      expect(Analyzer.overall(f), Severity.critical);
    });

    test('storage nearly full warns', () {
      final f = Analyzer.analyze(snap(storageTotal: 100, storageFree: 3));
      expect(f.any((x) => x.id == 'storage_critical'), isTrue);
    });

    test('iOS without RAM-available produces no RAM finding', () {
      final f = Analyzer.analyze(snap(ramTotal: 6000, os: 'iOS'));
      expect(f.any((x) => x.id.startsWith('ram')), isFalse);
    });
  });

  group('DeviceSnapshot.fromMap', () {
    test('missing keys stay null', () {
      final s = DeviceSnapshot.fromMap({'deviceName': 'X', 'osName': 'iOS'}, DateTime(2026));
      expect(s.ramAvailableBytes, isNull);
      expect(s.cpuUsagePercent, isNull);
      expect(s.batteryTemperatureC, isNull);
    });
  });

  group('AssistantEngine', () {
    test('answers without data honestly', () {
      expect(AssistantEngine.reply('máy bị giật', null), contains('chưa đọc được'));
    });

    test('never promises FPS', () {
      final r = AssistantEngine.reply('tăng fps game', snap());
      expect(r, contains('không thể hứa'));
    });

    test('iOS RAM answer says free RAM is unavailable', () {
      final r = AssistantEngine.reply('ram thế nào', snap(ramTotal: 6 * 1024 * 1024 * 1024, os: 'iOS'));
      expect(r, contains('không cho ứng dụng'));
    });
  });
}
