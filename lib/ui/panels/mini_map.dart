import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/place.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../map/google_map_view.dart';
import '../map/map_points.dart';
import '../map/osm_map_view.dart';
import '../theme.dart';

/// Detaydaki küçük, dokunulmaz harita: yalnızca yerin işareti.
class MiniMap extends StatelessWidget {
  const MiniMap({super.key, required this.place, this.height = 140});

  final Place place;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    final pins = [
      MapPin(
          id: place.id, point: (place.lat, place.lng), icon: categoryIcon(place.category), image: c.placeIcon(place.id))
    ];
    void none(Object? _) {}
    return ClipRRect(
      borderRadius: BorderRadius.circular(kButtonRadius),
      child: SizedBox(
        height: height,
        child: IgnorePointer(
          child: c.hasApiKey
              ? GoogleMapView(pins: pins, lines: const [], layer: c.mapLayer, onPinTap: none, onLongPress: none)
              : OsmMapView(
                  pins: pins,
                  lines: const [],
                  onPinTap: none,
                  onLongPress: none,
                  initialCenter: (place.lat, place.lng),
                  initialZoom: 14,
                ),
        ),
      ),
    );
  }
}
