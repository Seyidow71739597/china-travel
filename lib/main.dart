import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'platform/web_maps_loader.dart';
import 'state/app_controller.dart';
import 'ui/app.dart';
import 'ui/home/route_success.dart';
import 'ui/map/map_cache.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadGoogleMapsScript(const String.fromEnvironment('MAPS_API_KEY'));
  final controller = AppController();
  // Açılış ekranı en az bu kadar görünür (animasyon yarıda kesilmesin).
  final ready = Future.wait([
    controller.load(),
    configureMapCache(),
    preloadRouteSuccess(),
    Future<void>.delayed(const Duration(milliseconds: 1800)),
  ]);
  runApp(ChangeNotifierProvider.value(value: controller, child: TravelApp(ready: ready)));
  ready.then((_) {
    controller.checkOnline();
    controller.loadAppVersion();
  });
}
