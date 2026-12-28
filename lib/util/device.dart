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

/// Lets the user save [text] as a file. False if they cancel. Throws a
/// [PlatformException] if the file can't be written.
Future<bool> saveFile(String name, String text) async =>
    await _channel.invokeMethod<bool>('saveFile', {
      'name': name,
      'text': text,
    }) ??
    false;

/// The text of a file the user picks, or null if they cancel. Throws a
/// [PlatformException] if it can't be read, with the code `size` if it is over
/// 1 MB.
Future<String?> openFile() => _channel.invokeMethod<String>('openFile');
