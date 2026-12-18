import 'package:flutter/services.dart';

/// Receives CSV files opened with or shared into the app (Android).
///
/// The native side buffers the file and copies it to the cache directory;
/// everything here degrades to a no-op on platforms without the channel.
class CsvIntake {
  static const _channel = MethodChannel('bunksafe/csv');

  /// Path to a CSV that arrived while the app was closed, if any.
  static Future<String?> takeIncoming() async {
    try {
      return await _channel.invokeMethod<String>('getIncomingCsv');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Opens the system file picker and returns the chosen CSV's path.
  /// Returns null when the user cancels or the platform has no picker.
  static Future<String?> pickCsv() async {
    try {
      return await _channel.invokeMethod<String>('pickCsv');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Registers a callback for CSVs that arrive while the app is running.
  static void onReceived(Future<void> Function() handler) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'csvReceived') await handler();
    });
  }
}
