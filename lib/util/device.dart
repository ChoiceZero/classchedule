import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('classchedule/device');

/// What the app needs to know about the phone. Read once at startup.
class DeviceInfo {
  const DeviceInfo({this.accent});

  /// The main wallpaper color, from Android 12 on.
  final Color? accent;

  static Future<DeviceInfo> read() async {
    final info = (await _channel.invokeMapMethod<String, Object?>('info'))!;
    final accent = info['accent'] as int?;
    return DeviceInfo(accent: accent == null ? null : Color(accent));
  }
}
