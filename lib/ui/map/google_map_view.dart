import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import '../../models/leg.dart';
import '../../models/map_layer.dart';
import '../theme.dart';
import 'map_points.dart';

class GoogleMapView extends StatefulWidget {
  const GoogleMapView({
    super.key,
    required this.pins,
    required this.lines,
    required this.layer,
    required this.onLongPress,
    required this.onPinTap,
    this.focus,
    this.bottomPadding = 0,
  });

  final List<MapPin> pins;
  final List<MapLine> lines;
  final MapLayer layer;
  final LatLng? focus;
  final double bottomPadding;
  final void Function(LatLng gcj) onLongPress;
  final void Function(String id) onPinTap;

  @override
  State<GoogleMapView> createState() => _GoogleMapViewState();
}

class _GoogleMapViewState extends State<GoogleMapView> {
  static final _china = gm.CameraPosition(target: gm.LatLng(kChinaCenter.$1, kChinaCenter.$2), zoom: kMinZoom);

  gm.GoogleMapController? _map;
  final Map<String, gm.BitmapDescriptor> _icons = {};
  Set<gm.Marker> _markers = {};
  int _generation = 0;
  String _fitSig = '';

  @override
  void initState() {
    super.initState();
    _buildMarkers();
  }

  @override
  void didUpdateWidget(GoogleMapView old) {
    super.didUpdateWidget(old);
    _buildMarkers();
    _fit();
    if (widget.focus != null && widget.focus != old.focus) {
      final p = displayPoint(widget.focus!, widget.layer);
      _map?.animateCamera(gm.CameraUpdate.newLatLngZoom(gm.LatLng(p.$1, p.$2), 15));
    }
  }

  gm.LatLng _shown(LatLng p) {
    final s = displayPoint(p, widget.layer);
    return gm.LatLng(s.$1, s.$2);
  }

  Future<void> _buildMarkers() async {
    final gen = ++_generation;
    final out = <gm.Marker>{};
    for (final p in widget.pins) {
      final key = '${p.label ?? ''}|${p.icon.codePoint}|${p.isStart}|${p.done}';
      final icon = _icons[key] ??= await _pinBitmap(p);
      out.add(gm.Marker(
        markerId: gm.MarkerId(p.id),
        position: _shown(p.point),
        icon: icon,
        anchor: const Offset(0.5, 0.5),
        zIndexInt: p.isStart ? 0 : 1,
        onTap: p.isStart ? null : () => widget.onPinTap(p.id),
      ));
    }
    if (mounted && gen == _generation) setState(() => _markers = out);
  }

  /// İşaretler değiştiyse hepsini ekrana sığdırır.
  void _fit({bool force = false}) {
    final map = _map;
    if (map == null) return;
    final pts = [for (final p in widget.pins) _shown(p.point)];
    final sig = '${widget.layer}|${pts.map((p) => '${p.latitude},${p.longitude}').join(';')}';
    if (!force && sig == _fitSig) return;
    _fitSig = sig;
    if (pts.isEmpty) {
      map.moveCamera(gm.CameraUpdate.newCameraPosition(_china));
    } else if (pts.length == 1) {
      map.animateCamera(gm.CameraUpdate.newLatLngZoom(pts.first, 14));
    } else {
      double s = 90, n = -90, w = 180, e = -180;
      for (final p in pts) {
        if (p.latitude < s) s = p.latitude;
        if (p.latitude > n) n = p.latitude;
        if (p.longitude < w) w = p.longitude;
        if (p.longitude > e) e = p.longitude;
      }
      map.animateCamera(gm.CameraUpdate.newLatLngBounds(
          gm.LatLngBounds(southwest: gm.LatLng(s, w), northeast: gm.LatLng(n, e)), 64));
    }
  }

  static Future<gm.BitmapDescriptor> _pinBitmap(MapPin p) async {
    const size = 96.0;
    const center = Offset(size / 2, size / 2);
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.drawCircle(center, size / 2, Paint()..color = Colors.white);
    canvas.drawCircle(center, size / 2 - 7, Paint()..color = p.isStart ? kBlue : (p.done ? kGrey : kNavy));
    final tp = TextPainter(
      textDirection: TextDirection.ltr,
      text: p.label != null
          ? TextSpan(
              text: p.label,
              style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w700))
          : TextSpan(
              text: String.fromCharCode(p.icon.codePoint),
              style: TextStyle(
                  fontFamily: p.icon.fontFamily,
                  package: p.icon.fontPackage,
                  fontSize: 50,
                  color: Colors.white)),
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
    final img = await rec.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return gm.BitmapDescriptor.bytes(bytes!.buffer.asUint8List(), width: 34, height: 34);
  }

  @override
  Widget build(BuildContext context) {
    return gm.GoogleMap(
      initialCameraPosition: _china,
      minMaxZoomPreference: const gm.MinMaxZoomPreference(kMinZoom, null),
      cameraTargetBounds: gm.CameraTargetBounds(gm.LatLngBounds(
        southwest: gm.LatLng(kChinaSouthWest.$1, kChinaSouthWest.$2),
        northeast: gm.LatLng(kChinaNorthEast.$1, kChinaNorthEast.$2),
      )),
      mapType: widget.layer == MapLayer.satellite ? gm.MapType.hybrid : gm.MapType.normal,
      markers: _markers,
      polylines: {
        for (var i = 0; i < widget.lines.length; i++)
          gm.Polyline(
            polylineId: gm.PolylineId('l$i'),
            points: [for (final p in widget.lines[i].points) _shown(p)],
            color: kBlue,
            width: 5,
            patterns: widget.lines[i].estimated
                ? [gm.PatternItem.dash(18), gm.PatternItem.gap(10)]
                : const [],
          ),
      },
      padding: EdgeInsets.only(top: 72, bottom: widget.bottomPadding),
      zoomControlsEnabled: false,
      mapToolbarEnabled: false,
      myLocationButtonEnabled: false,
      onMapCreated: (m) {
        _map = m;
        _fit(force: true);
      },
      onLongPress: (p) => widget.onLongPress(storedPoint((p.latitude, p.longitude), widget.layer)),
    );
  }
}
