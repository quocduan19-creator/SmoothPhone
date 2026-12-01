import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/device_snapshot.dart';

/// Reads real device metrics through a native platform channel.
///
/// Native side: android/.../MainActivity.kt and ios/Runner/AppDelegate.swift.
/// If the channel fails, [read] throws [DeviceReadException] instead of
/// returning made-up data.
class DeviceReadException implements Exception {
  DeviceReadException(this.message);
  final String message;
  @override
  String toString() => message;
}

class DeviceService {
  static const MethodChannel _channel = MethodChannel('smoothphone/device');

  Future<DeviceSnapshot> read() async {
    if (!Platform.isAndroid && !Platform.isIOS) {
      throw DeviceReadException(
        'SmoothPhone AI chỉ đọc được số liệu thật trên Android và iOS.',
      );
    }
    try {
      final result = await _channel.invokeMapMethod<Object?, Object?>('getSnapshot');
      if (result == null) {
        throw DeviceReadException('Hệ điều hành không trả về dữ liệu thiết bị.');
      }
      return DeviceSnapshot.fromMap(result, DateTime.now());
    } on PlatformException catch (e) {
      throw DeviceReadException('Không đọc được dữ liệu thiết bị: ${e.message ?? e.code}');
    } on MissingPluginException {
      throw DeviceReadException('Cầu nối native chưa được cài đặt trên nền tảng này.');
    }
  }

  /// Deletes only this app's own cache directory. Never touches other apps.
  Future<int?> clearOwnCache() async {
    try {
      final freed = await _channel.invokeMethod<int>('clearOwnCache');
      return freed;
    } on PlatformException catch (e) {
      debugPrint('clearOwnCache failed: ${e.code}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// Opens a system settings page. Returns false when the OS refuses.
  /// [target] is one of: battery, storage, developer, app.
  Future<bool> openSettings(String target) async {
    try {
      final ok = await _channel.invokeMethod<bool>('openSettings', {'target': target});
      return ok ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }
}
