import 'package:flutter/foundation.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:path_provider/path_provider.dart';

/// Bir kez görülen harita parçası bu kadar süre internetsiz de kullanılır.
const kTileFreshAge = Duration(days: 30);

/// flutter_map'in tekil önbelleğini kalıcı klasörde ve 30 günlük tazelikle kurar.
/// Sonra oluşturulan tüm `TileLayer`'lar bu örneği kullanır. Web'de tarayıcı önbelleği yeter.
Future<void> configureMapCache() async {
  if (kIsWeb) return;
  try {
    final dir = await getApplicationSupportDirectory();
    BuiltInMapCachingProvider.getOrCreateInstance(
      cacheDirectory: '${dir.path}/map_tiles',
      overrideFreshAge: kTileFreshAge,
    );
  } catch (_) {
    // klasör alınamazsa flutter_map varsayılan (geçici) önbelleğini kullanır
  }
}
