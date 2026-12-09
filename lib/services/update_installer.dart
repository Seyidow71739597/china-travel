import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:ota_update/ota_update.dart';
import 'package:url_launcher/url_launcher.dart';

/// APK'yı indirip kurulum ekranını açar. Akış 0..1 ilerleme verir; hata → akış hatası.
abstract class UpdateInstaller {
  Stream<double> install(String apkUrl);
}

/// Android: uygulama içinde indirir, bitince Android'in «Güncelle» ekranı açılır.
/// Web (Chrome önizleme): bağlantıyı tarayıcıda açar.
class DeviceUpdateInstaller implements UpdateInstaller {
  @override
  Stream<double> install(String apkUrl) async* {
    if (kIsWeb) {
      await launchUrl(Uri.parse(apkUrl), mode: LaunchMode.externalApplication);
      yield 1.0;
      return;
    }
    // her seferinde yeni nesne: eklenti akışı nesne başına bir kez kurulur
    await for (final e in OtaUpdate().execute(apkUrl, destinationFilename: 'china-travel.apk')) {
      switch (e.status) {
        case OtaStatus.DOWNLOADING:
          yield ((double.tryParse(e.value ?? '') ?? 0) / 100).clamp(0.0, 1.0);
        case OtaStatus.INSTALLING:
        case OtaStatus.INSTALLATION_DONE:
          yield 1.0;
          return;
        case OtaStatus.CANCELED:
          return;
        default:
          throw StateError('${e.status}: ${e.value}');
      }
    }
  }
}
