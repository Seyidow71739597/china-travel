import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'platform/web_maps_loader.dart';
import 'services/favicon_service.dart';
import 'services/thumbnailer.dart';
import 'state/app_controller.dart';
import 'ui/app.dart';
import 'ui/home/route_success.dart';
import 'ui/map/map_cache.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadGoogleMapsScript(const String.fromEnvironment('MAPS_API_KEY'));
  // kapaklar yalnızca gerçek uygulamada üretilir (testler motor çalıştırmaz)
  final controller = AppController(thumbs: DeviceThumbnailer(), favicons: FaviconService());
  // Açılış ekranı en az bu kadar görünür (animasyon yarıda kesilmesin).
  final ready = Future.wait([
    // yarım kalmış tam aktarım değiştirmesi varsa önce eski veri geri gelir, sonra yüklenir
    controller.transfer.recover().then((_) => controller.load()),
    controller.loadRegions(),
    configureMapCache(),
    preloadRouteSuccess(),
    Future<void>.delayed(const Duration(milliseconds: 1800)),
  ]);
  runApp(ChangeNotifierProvider.value(value: controller, child: TravelApp(ready: ready)));
  // bağlantı, sürüm; güncellemeden sonra «näme üýtgedi», internet varsa yeni sürüm penceresi
  ready.then((_) => controller.startupChecks());
}
