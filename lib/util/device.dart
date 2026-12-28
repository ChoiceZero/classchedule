import 'package:flutter/services.dart';

const MethodChannel _channel = MethodChannel('classchedule/device');

/// What the app needs to know about the phone. Read once at startup.
class DeviceInfo {
  const DeviceInfo({
    this.version = 'dev',
    this.android = 'unknown',
    this.accent,
  });

  final String version;
  final String android;

  /// The main wallpaper color, from Android 12 on.
  final Color? accent;

  static Future<DeviceInfo> read() async {
    final info = (await _channel.invokeMapMethod<String, Object?>('info'))!;
    final accent = info['accent'] as int?;
    return DeviceInfo(
      version: info['version']! as String,
      android: info['android']! as String,
      accent: accent == null ? null : Color(accent),
    );
  }
}

/// Opens [url] in the browser. False if the phone has none.
Future<bool> openUrl(String url) async =>
    await _channel.invokeMethod<bool>('open', url) ?? false;
