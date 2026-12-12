import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/leg.dart';
import '../../state/app_controller.dart';
import '../map/google_map_view.dart';
import '../map/osm_map_view.dart';

/// Tam ekran harita; basılı tutulan nokta (GCJ-02) döner, geri çıkılırsa null.
Future<LatLng?> pickPointOnMap(BuildContext context) =>
    Navigator.of(context).push<LatLng>(MaterialPageRoute(builder: (_) => const _MapPickPage()));

class _MapPickPage extends StatelessWidget {
  const _MapPickPage();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    void pick(LatLng p) => Navigator.pop(context, p);
    void none(String _) {}
    return Scaffold(
      appBar: AppBar(title: Text(l.pickOnMapHint)),
      body: c.hasApiKey
          ? GoogleMapView(
              pins: const [], lines: const [], layer: c.mapLayer, onPinTap: none, onLongPress: pick, regions: c.regions)
          : OsmMapView(pins: const [], lines: const [], onPinTap: none, onLongPress: pick, regions: c.regions),
    );
  }
}
