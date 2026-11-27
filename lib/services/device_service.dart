import 'dart:convert';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/widgets.dart';
import 'package:device_info_plus/device_info_plus.dart';

class DeviceService {
  static Future<String> getUniqueDeviceId() async {
    final DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();

    try {
      if (kIsWeb) {
        final WebBrowserInfo webInfo = await deviceInfo.webBrowserInfo;

        // Ambil spesifikasi fisik perangkat (identik di Chrome, Safari, Firefox, maupun Mode Samaran)
        final view = WidgetsBinding.instance.platformDispatcher.views.first;
        final int physicalWidth = view.physicalSize.width.round();
        final int physicalHeight = view.physicalSize.height.round();
        final String pixelRatio = view.devicePixelRatio.toStringAsFixed(2);

        final String platform = webInfo.platform ?? 'unknown_os';
        final int cpuCores = webInfo.hardwareConcurrency ?? 0;
        final String memory = (webInfo.deviceMemory ?? 0).toString();
        final int tzOffset = DateTime.now().timeZoneOffset.inMinutes;

        // Gabungkan seluruh karakteristik perangkat keras tanpa nama browser
        final String rawHardwareSignature =
            '$platform|${physicalWidth}x$physicalHeight@$pixelRatio|cpu:$cpuCores|ram:$memory|tz:$tzOffset';

        // Buat hash deterministik yang konsisten di semua sesi & browser pada HP yang sama
        final String fingerprintHash = _generateStableHash(rawHardwareSignature);
        return 'hw_web_$fingerprintHash';
      }

      // Jalur Native APK Android tetap menggunakan ID perangkat fisik asli
      if (defaultTargetPlatform == TargetPlatform.android) {
        final AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
        return androidInfo.id;
      }

      if (defaultTargetPlatform == TargetPlatform.iOS) {
        final IosDeviceInfo iosInfo = await deviceInfo.iosInfo;
        return iosInfo.identifierForVendor ?? 'ios_unknown_device';
      }

      return 'device_generic_unknown';
    } catch (e) {
      return 'fallback_device_${DateTime.now().millisecondsSinceEpoch}';
    }
  }

  /// Menghasilkan kode hash 64-bit stabil (FNV-1a) dari string spesifikasi perangkat keras
  static String _generateStableHash(String input) {
    final List<int> bytes = utf8.encode(input);
    int hash1 = 0x811c9dc5;
    int hash2 = 0x01000193;

    for (final int byte in bytes) {
      hash1 ^= byte;
      hash1 = (hash1 * 0x01000193) & 0xFFFFFFFF;
      hash2 ^= (byte + 0x9e);
      hash2 = (hash2 * 0x85ebca6b) & 0xFFFFFFFF;
    }

    return '${hash1.toRadixString(16).padLeft(8, '0')}${hash2.toRadixString(16).padLeft(8, '0')}';
  }
}