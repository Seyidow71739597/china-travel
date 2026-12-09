import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as ll;

import '../../models/leg.dart';
import '../theme.dart';
import 'map_points.dart';

/// Google anahtarı yokken OpenStreetMap haritası. OSM WGS-84 kullanır:
/// GCJ-02 noktalar çizimden önce çevrilir, dokunulan nokta geri çevrilir.
class OsmMapView extends StatefulWidget {
  const OsmMapView({
    super.key,
    required this.pins,
    required this.lines,
    required this.onLongPress,
    required this.onPinTap,
    this.focus,
    this.bottomPadding = 0,
  });

  final List<MapPin> pins;
  final List<MapLine> lines;
  final LatLng? focus;
  final double bottomPadding;
  final void Function(LatLng gcj) onLongPress;
  final void Function(String id) onPinTap;

  @override
  State<OsmMapView> createState() => _OsmMapViewState();
}

class _OsmMapViewState extends State<OsmMapView> {
  final _map = MapController();
  bool _ready = false;
  String _fitSig = '';

  static ll.LatLng _shown(LatLng gcj) {
    final w = wgsOf(gcj);
    return ll.LatLng(w.$1, w.$2);
  }

  @override
  void didUpdateWidget(OsmMapView old) {
    super.didUpdateWidget(old);
    _fit();
    if (_ready && widget.focus != null && widget.focus != old.focus) {
      _map.move(_shown(widget.focus!), 15);
    }
  }

  void _fit({bool force = false}) {
    if (!_ready) return;
    final pts = [for (final p in widget.pins) _shown(p.point)];
    final sig = pts.map((p) => '${p.latitude},${p.longitude}').join(';');
    if (!force && sig == _fitSig) return;
    _fitSig = sig;
    if (pts.isEmpty) return;
    if (pts.length == 1) {
      _map.move(pts.first, 14);
    } else {
      _map.fitCamera(CameraFit.coordinates(
        coordinates: pts,
        padding: EdgeInsets.fromLTRB(48, 96, 48, widget.bottomPadding + 32),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter: ll.LatLng(kChinaCenter.$1, kChinaCenter.$2),
        initialZoom: kMinZoom,
        minZoom: kMinZoom,
        // Yalnızca Çin: haritanın merkezi Çin sınırlarından çıkamaz.
        cameraConstraint: CameraConstraint.containCenter(
          bounds: LatLngBounds(
            ll.LatLng(kChinaSouthWest.$1, kChinaSouthWest.$2),
            ll.LatLng(kChinaNorthEast.$1, kChinaNorthEast.$2),
          ),
        ),
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
        onMapReady: () {
          _ready = true;
          _fit(force: true);
        },
        onLongPress: (_, p) => widget.onLongPress(gcjOf((p.latitude, p.longitude))),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.travelplanner.travel_planner',
        ),
        PolylineLayer(polylines: [
          for (final line in widget.lines)
            Polyline(
              points: [for (final p in line.points) _shown(p)],
              color: kBlue,
              strokeWidth: 4,
              pattern: line.estimated ? StrokePattern.dashed(segments: const [14, 8]) : const StrokePattern.solid(),
            ),
        ]),
        MarkerLayer(markers: [
          for (final p in widget.pins)
            Marker(
              point: _shown(p.point),
              width: 34,
              height: 34,
              child: GestureDetector(
                onTap: p.isStart ? null : () => widget.onPinTap(p.id),
                child: Container(
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.isStart ? kBlue : (p.done ? kGrey : kNavy),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                  ),
                  child: p.label != null
                      ? Text(p.label!,
                          style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700))
                      : Icon(p.icon, size: 17, color: Colors.white),
                ),
              ),
            ),
        ]),
        // OpenStreetMap kullanım şartı: kaynak görünür olmalı (küçük, sağ altta)
        Align(
          alignment: Alignment.bottomRight,
          child: Padding(
            padding: EdgeInsets.only(bottom: widget.bottomPadding + 4, right: 6),
            child: DecoratedBox(
              decoration: BoxDecoration(color: const Color(0x99FFFFFF), borderRadius: BorderRadius.circular(4)),
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                child: Text('© OpenStreetMap', style: TextStyle(fontSize: 9, color: Color(0x99111827))),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
