import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart' as gm;

import '../../models/leg.dart';
import '../../models/map_layer.dart';
import '../../services/china_regions.dart';
import '../theme.dart';
import 'map_anim.dart';
import 'map_points.dart';
import 'map_style.dart';
import 'region_style.dart';

class GoogleMapView extends StatefulWidget {
  const GoogleMapView({
    super.key,
    required this.pins,
    required this.lines,
    required this.layer,
    required this.onLongPress,
    required this.onPinTap,
    this.focus,
    this.focusZoom = 15,
    this.bottomPadding = 0,
    this.fitRequest = 0,
    this.regions,
    this.selectedRegion,
    this.onRegionTap,
    this.resetRequest = 0,
    this.northRequest = 0,
    this.onBearing,
    this.myLocation,
  });

  final List<MapPin> pins;
  final List<MapLine> lines;
  final MapLayer layer;
  final LatLng? focus;

  /// [focus] noktasına bu yakınlıkla gidilir (yer 15, şehir 11, eyalet 6).
  final double focusZoom;
  final double bottomPadding;

  /// Her artışta bütün işaretler ekrana sığdırılır («Bütin ugry görkez»).
  final int fitRequest;
  final void Function(LatLng gcj) onLongPress;
  final void Function(String id) onPinTap;

  /// Çin sınırı ve eyaletler; null ise çizilmez (küçük harita).
  final ChinaRegions? regions;

  /// Seçili eyalet; seçimi üst ekran tutar. Dokununca ad, seçiliye ya da dışarı dokununca null.
  final String? selectedRegion;
  final ValueChanged<String?>? onRegionTap;

  /// Her artışta Çin'in tamamı ekrana sığdırılır.
  final int resetRequest;

  /// Her artışta harita kuzeye döndürülür (pusula).
  final int northRequest;

  /// Kamera durunca haritanın dönüş açısı (derece; 0 = kuzey yukarı).
  final ValueChanged<double>? onBearing;

  /// Telefonun konumu (GCJ-02); mavi nokta.
  final LatLng? myLocation;

  @override
  State<GoogleMapView> createState() => _GoogleMapViewState();
}

class _GoogleMapViewState extends State<GoogleMapView> with TickerProviderStateMixin {
  // Ölçülü animasyonlar; çizimler her karede değil [kAnimSteps] adımda yenilenir.
  late final _intro = _anim(kIntroDuration);
  late final _route = _anim(kRouteDrawDuration);
  late final _select = _anim(kSelectAnimation);
  late final _fade = _anim(kLabelFade);
  late final _pulse = _anim(kPulseDuration, start: 0);
  final Map<AnimationController, int> _steps = {};
  bool _reduce = false;

  AnimationController _anim(Duration d, {double start = 1}) {
    final c = AnimationController(vsync: this, duration: d, value: start);
    c.addListener(() {
      final step = animStep(c.value);
      if (_steps[c] != step) {
        _steps[c] = step;
        setState(() {});
      }
    });
    return c;
  }

  double _t(AnimationController c) => (_steps[c] ?? animStep(c.value)) / kAnimSteps;

  void _play(AnimationController c) => _reduce ? c.value = 1 : c.forward(from: 0);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = reduceMotionOf(context);
  }

  @override
  void dispose() {
    for (final c in [_intro, _route, _select, _fade, _pulse]) {
      c.dispose();
    }
    super.dispose();
  }

  static String _linesSig(List<MapLine> lines) =>
      lines.map((l) => '${l.points.length}:${l.points.isEmpty ? '' : l.points.last}').join('|');

  static final _china = gm.CameraPosition(target: gm.LatLng(kChinaCenter.$1, kChinaCenter.$2), zoom: kMinZoom);

  gm.GoogleMapController? _map;
  final Map<String, gm.BitmapDescriptor> _icons = {};
  Set<gm.Marker> _markers = {};
  int _generation = 0;
  String _fitSig = '';

  // Bölge verisi WGS-84: yol haritasında (GCJ-02) çevrilir, uyduda olduğu gibi. Katman başına bir kez.
  String _regionsKey = '';
  List<List<gm.LatLng>> _outline = const [];
  List<List<gm.LatLng>> _provinceRings = const [];
  double _zoom = kMinZoom;

  /// Kesikli/düz sınır ve Google yazıları yakınlığa göre; yalnızca eşik geçilince yeniden çizilir.
  MapDetail _detail = MapDetail.country;
  bool _roadLabels = false;
  Set<gm.Marker> _labels = {};
  String _labelSig = '';
  final Map<String, gm.BitmapDescriptor> _labelIcons = {};

  gm.LatLng _regionPoint(LatLng wgs) {
    final p = widget.layer == MapLayer.normal ? gcjOf(wgs) : wgs;
    return gm.LatLng(p.$1, p.$2);
  }

  String? get _selected => widget.selectedRegion;
  gm.CameraPosition? _camera;
  double _bearing = 0;
  gm.BitmapDescriptor? _meIcon;

  List<List<gm.LatLng>> _selectedRings(double t) {
    final p = _selected == null ? null : widget.regions?.byName(_selected!);
    if (p == null) return const [];
    final f = 1 + (kSelectedScale - 1) * t;
    return [
      for (final ring in p.rings) [for (final x in scaleRing(ring, p.label, f)) _regionPoint(x)]
    ];
  }

  void _prepareRegions() {
    final r = widget.regions;
    final key = '${identityHashCode(r)}|${widget.layer}';
    if (key == _regionsKey) return;
    _regionsKey = key;
    _labelSig = '';
    _outline = r == null
        ? const []
        : [
            for (final ring in r.outline) [for (final p in ring) _regionPoint(p)]
          ];
    _provinceRings = r == null
        ? const []
        : [
            for (final pr in r.provinces)
              for (final ring in pr.rings) [for (final p in ring) _regionPoint(p)]
          ];
    // build içinden çağrılır: setState build bittikten sonra olsun.
    Future.microtask(_buildLabels);
  }

  Future<void> _buildLabels() async {
    final r = widget.regions;
    final picked = r == null ? const <MapLabel>[] : pickMapLabels(r, _zoom);
    final sig = '${widget.layer}|${picked.map((l) => l.name).join(',')}';
    if (sig == _labelSig) return;
    _labelSig = sig;
    final out = <gm.Marker>{};
    for (final l in picked) {
      final id = '${l.kind.name}-${l.name}';
      final icon = _labelIcons[id] ??= await _labelBitmap(l);
      out.add(gm.Marker(
        markerId: gm.MarkerId('label-$id'),
        position: _regionPoint(l.point),
        icon: icon,
        // Şehirde nokta tam konumda dursun (nokta solda, 7 px içeride).
        anchor: l.kind == LabelKind.city ? Offset(7 / labelWidth(l.name, l.kind), 0.5) : const Offset(0.5, 0.5),
        consumeTapEvents: false,
        zIndexInt: -1,
      ));
    }
    if (mounted && sig == _labelSig) {
      setState(() => _labels = out);
      _play(_fade);
    }
  }

  static Future<gm.BitmapDescriptor> _labelBitmap(MapLabel l) async {
    const scale = 3.0;
    final city = l.kind == LabelKind.city;
    const h = 18.0;
    final w = labelWidth(l.name, l.kind);
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec)..scale(scale);
    final tp = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(text: l.name, style: city ? kCityLabelStyle : kRegionLabelStyle),
    )..layout(maxWidth: city ? w - 16 : w);
    if (city) {
      canvas.drawCircle(const Offset(7, h / 2), 4, Paint()..color = Colors.white);
      canvas.drawCircle(const Offset(7, h / 2), 2.6, Paint()..color = kCityDot);
      tp.paint(canvas, Offset(15, (h - tp.height) / 2));
    } else {
      tp.paint(canvas, Offset((w - tp.width) / 2, (h - tp.height) / 2));
    }
    final img = await rec.endRecording().toImage((w * scale).ceil(), (h * scale).ceil());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return gm.BitmapDescriptor.bytes(bytes!.buffer.asUint8List(), width: w, height: h);
  }

  void _onCameraIdle() {
    final bearing = _camera?.bearing ?? 0;
    if (bearing != _bearing) {
      _bearing = bearing;
      widget.onBearing?.call(bearing);
    }
    final detail = detailFor(_zoom);
    final roads = _zoom >= kRoadLabelZoom;
    if (detail != _detail || roads != _roadLabels) {
      setState(() {
        _detail = detail;
        _roadLabels = roads;
      });
    }
    _buildLabels();
  }

  /// Çin'in tamamını üst çubuk ve alt panel dışında kalan alana sığdırır.
  void _fitChina({bool animate = false}) {
    final update = gm.CameraUpdate.newLatLngBounds(
        gm.LatLngBounds(
          southwest: gm.LatLng(kChinaSouthWest.$1, kChinaSouthWest.$2),
          northeast: gm.LatLng(kChinaNorthEast.$1, kChinaNorthEast.$2),
        ),
        16);
    animate ? _map?.animateCamera(update) : _map?.moveCamera(update);
  }

  @override
  void initState() {
    super.initState();
    _buildMarkers();
  }

  @override
  void didUpdateWidget(GoogleMapView old) {
    super.didUpdateWidget(old);
    _buildMarkers();
    _fit(force: widget.fitRequest != old.fitRequest);
    if (widget.lines.isNotEmpty && _linesSig(widget.lines) != _linesSig(old.lines)) _play(_route);
    if (_map != null && !outlineIntroPlayed && widget.regions != null) {
      outlineIntroPlayed = true;
      _play(_intro);
    }
    if (widget.selectedRegion != old.selectedRegion && widget.selectedRegion != null) _play(_select);
    if (widget.myLocation != null && widget.myLocation != old.myLocation && !_reduce) {
      _pulse.repeat(count: kPulseCount).whenComplete(() {
        if (mounted) setState(() => _pulse.value = 0);
      });
    }
    if (widget.resetRequest != old.resetRequest) _fitChina(animate: true);
    if (widget.northRequest != old.northRequest && _camera != null) {
      _map?.animateCamera(gm.CameraUpdate.newCameraPosition(
          gm.CameraPosition(target: _camera!.target, zoom: _camera!.zoom, tilt: 0, bearing: 0)));
    }
    if (widget.focus != null && widget.focus != old.focus) {
      final p = displayPoint(widget.focus!, widget.layer);
      _map?.animateCamera(gm.CameraUpdate.newLatLngZoom(gm.LatLng(p.$1, p.$2), widget.focusZoom));
    }
  }

  gm.LatLng _shown(LatLng p) {
    final s = displayPoint(p, widget.layer);
    return gm.LatLng(s.$1, s.$2);
  }

  Future<void> _buildMarkers() async {
    final gen = ++_generation;
    final out = <gm.Marker>{};
    final me = widget.myLocation;
    if (me != null) {
      final icon = _meIcon ??= await _meBitmap();
      out.add(gm.Marker(
        markerId: const gm.MarkerId('__me'),
        position: _shown(me),
        icon: icon,
        anchor: const Offset(0.5, 0.5),
        zIndexInt: 2,
        consumeTapEvents: false,
      ));
    }
    for (final p in widget.pins) {
      final img = p.label == null ? p.image : null;
      final key = '${p.label ?? ''}|${p.icon.codePoint}|${p.isStart}|${p.isEnd}|${p.done}'
          '|${img == null ? '' : '${p.id}:${identityHashCode(img)}'}';
      final icon = _icons[key] ??= await _pinBitmap(p);
      out.add(gm.Marker(
        markerId: gm.MarkerId(p.id),
        position: _shown(p.point),
        icon: icon,
        anchor: const Offset(0.5, 0.5),
        zIndexInt: p.isStart ? 0 : 1,
        alpha: p.dimmed ? kDimmedPinAlpha : 1,
        onTap: p.isStart ? null : () => widget.onPinTap(p.id),
      ));
    }
    if (mounted && gen == _generation) setState(() => _markers = out);
  }

  String _pinSig() => '${widget.layer}|${widget.pins.map((p) => '${p.point.$1},${p.point.$2}').join(';')}';

  /// İşaretler değiştiyse hepsini ekrana sığdırır.
  void _fit({bool force = false}) {
    final map = _map;
    if (map == null) return;
    final pts = [for (final p in widget.pins) _shown(p.point)];
    final sig = _pinSig();
    if (!force && sig == _fitSig) return;
    _fitSig = sig;
    if (pts.isEmpty) {
      _fitChina();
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
      map.animateCamera(
          gm.CameraUpdate.newLatLngBounds(gm.LatLngBounds(southwest: gm.LatLng(s, w), northeast: gm.LatLng(n, e)), 64));
    }
  }

  static Future<gm.BitmapDescriptor> _meBitmap() async {
    const size = 66.0, c = Offset(size / 2, size / 2);
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.drawCircle(c, size / 2, Paint()..color = kMyLocationColor.withValues(alpha: 0.18));
    canvas.drawCircle(c, size / 4 + 4, Paint()..color = Colors.white);
    canvas.drawCircle(c, size / 4 - 2, Paint()..color = kMyLocationColor);
    final img = await rec.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return gm.BitmapDescriptor.bytes(bytes!.buffer.asUint8List(), width: 22, height: 22);
  }

  static Future<gm.BitmapDescriptor> _pinBitmap(MapPin p) async {
    const size = 96.0;
    const center = Offset(size / 2, size / 2);
    final rec = ui.PictureRecorder();
    final canvas = Canvas(rec);
    canvas.drawCircle(center, size / 2, Paint()..color = Colors.white);
    final ring = p.isStart ? kBlue : (p.done ? kGrey : (p.isEnd ? kEndColor : kNavy));
    canvas.drawCircle(center, size / 2 - 7, Paint()..color = ring);
    final image = p.label == null && p.image != null ? await _decode(p.image!, 56) : null;
    if (image != null) {
      // site ikonu: renkli halka içinde beyaz daire, ortasında resim
      canvas.drawCircle(center, size / 2 - 14, Paint()..color = Colors.white);
      const box = 56.0;
      paintImage(
          canvas: canvas,
          rect: Rect.fromCenter(center: center, width: box, height: box),
          image: image,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium);
      return _encode(rec, size);
    }
    final tp = TextPainter(
      textDirection: TextDirection.ltr,
      text: p.label != null
          ? TextSpan(
              text: p.label, style: const TextStyle(color: Colors.white, fontSize: 42, fontWeight: FontWeight.w700))
          : TextSpan(
              text: String.fromCharCode(p.icon.codePoint),
              style: TextStyle(
                  fontFamily: p.icon.fontFamily, package: p.icon.fontPackage, fontSize: 50, color: Colors.white)),
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
    return _encode(rec, size);
  }

  static Future<gm.BitmapDescriptor> _encode(ui.PictureRecorder rec, double size) async {
    final img = await rec.endRecording().toImage(size.toInt(), size.toInt());
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    return gm.BitmapDescriptor.bytes(bytes!.buffer.asUint8List(), width: 34, height: 34);
  }

  /// Site ikonunu çözer; bozuksa null (kategori ikonu çizilir).
  static Future<ui.Image?> _decode(Uint8List bytes, int px) async {
    try {
      final codec = await ui.instantiateImageCodec(bytes, targetWidth: px);
      return (await codec.getNextFrame()).image;
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    _prepareRegions();
    final regions = widget.regions;
    final selT = _t(_select);
    final selected = _selectedRings(selT);
    final outline = [for (final ring in _outline) partialPath(ring, _t(_intro))];
    final routeT = _t(_route);
    final me = widget.myLocation;
    final pulseOn = me != null && _pulse.isAnimating;
    return gm.GoogleMap(
      initialCameraPosition: _china,
      minMaxZoomPreference: const gm.MinMaxZoomPreference(kMinZoom, null),
      cameraTargetBounds: gm.CameraTargetBounds(gm.LatLngBounds(
        southwest: gm.LatLng(kChinaSouthWest.$1, kChinaSouthWest.$2),
        northeast: gm.LatLng(kChinaNorthEast.$1, kChinaNorthEast.$2),
      )),
      mapType: widget.layer == MapLayer.satellite ? gm.MapType.hybrid : gm.MapType.normal,
      style:
          googleMapStyle(zoom: _roadLabels ? kRoadLabelZoom : kMinZoom, satellite: widget.layer == MapLayer.satellite),
      markers: {
        ..._markers,
        for (final m in _labels) m.copyWith(alphaParam: _t(_fade)),
      },
      circles: {
        if (pulseOn)
          gm.Circle(
            circleId: const gm.CircleId('my-location-pulse'),
            center: _shown(me),
            radius: metersPerPixel(me.$1, _zoom) * (11 + 22 * _pulse.value),
            fillColor: kMyLocationColor.withValues(alpha: 0.3 * (1 - _pulse.value)),
            strokeWidth: 0,
          ),
      },
      polygons: {
        if (regions != null)
          gm.Polygon(
            polygonId: const gm.PolygonId('outside-china'),
            points: [for (final p in kWorldRing) gm.LatLng(p.$1, p.$2)],
            holes: _outline,
            fillColor: kOutsideMask,
            strokeWidth: 0,
          ),
        for (var i = 0; i < _outline.length; i++)
          gm.Polygon(
            polygonId: gm.PolygonId('china-tint$i'),
            points: _outline[i],
            fillColor: kChinaTint,
            strokeWidth: 0,
            consumeTapEvents: false,
          ),
        if (selected.isNotEmpty) ...[
          gm.Polygon(
            polygonId: const gm.PolygonId('selected-dim'),
            points: [for (final p in kWorldRing) gm.LatLng(p.$1, p.$2)],
            holes: selected,
            fillColor: kSelectedDim.withValues(alpha: kSelectedDim.a * selT),
            strokeWidth: 0,
            zIndex: 1,
          ),
          for (var i = 0; i < selected.length; i++)
            gm.Polygon(
              polygonId: gm.PolygonId('selected$i'),
              points: selected[i],
              fillColor: kSelectedFill.withValues(alpha: kSelectedFill.a * selT),
              strokeColor: kSelectedBorder,
              strokeWidth: (1 + 2 * selT).round(),
              zIndex: 2,
            ),
        ],
      },
      polylines: {
        for (var i = 0; i < widget.lines.length; i++) ...[
          // beyaz alt çizgi: rota her zeminde okunsun
          gm.Polyline(
            polylineId: gm.PolylineId('l$i-under'),
            points: partialPath([for (final p in widget.lines[i].points) _shown(p)], routeT),
            color: Colors.white,
            width: 9,
          ),
          gm.Polyline(
            polylineId: gm.PolylineId('l$i'),
            points: partialPath([for (final p in widget.lines[i].points) _shown(p)], routeT),
            color: kBlue,
            width: 5,
            zIndex: 1,
            patterns: widget.lines[i].estimated ? [gm.PatternItem.dash(18), gm.PatternItem.gap(10)] : const [],
          ),
        ],
        // Çok yakında sadeleştirilmiş eyalet çizgisi yanlış yerden geçebilir: gizli.
        if (!_roadLabels)
          for (var i = 0; i < _provinceRings.length; i++)
            gm.Polyline(
              polylineId: gm.PolylineId('province$i'),
              points: _provinceRings[i],
              color: kProvinceColor,
              width: kProvinceWidth.round(),
              zIndex: -3,
            ),
        for (var i = 0; i < outline.length; i++) ...[
          gm.Polyline(
            polylineId: gm.PolylineId('outline-halo$i'),
            points: outline[i],
            color: kOutlineHalo,
            width: kOutlineHaloWidth.round(),
            zIndex: -2,
          ),
          gm.Polyline(
            polylineId: gm.PolylineId('outline$i'),
            points: outline[i],
            color: kOutlineColor,
            width: kOutlineWidth.round(),
            zIndex: -1,
            patterns: _detail == MapDetail.country ? [gm.PatternItem.dash(14), gm.PatternItem.gap(7)] : const [],
          ),
        ],
      },
      padding: EdgeInsets.only(top: kMapTopInset, bottom: widget.bottomPadding),
      zoomControlsEnabled: false,
      // web: Google'ın kamera düğmesi bizim sağ kontrollerimizle çakışmasın
      webCameraControlEnabled: false,
      mapToolbarEnabled: false,
      myLocationButtonEnabled: false,
      onMapCreated: (m) {
        _map = m;
        // Açılışta kamera biraz uzaktan Çin'in tamamına süzülür; sınır bir kez çizilir.
        _fitChina(animate: !_reduce);
        _fitSig = _pinSig();
        if (!outlineIntroPlayed && widget.regions != null) {
          outlineIntroPlayed = true;
          _play(_intro);
        }
      },
      onLongPress: (p) => widget.onLongPress(storedPoint((p.latitude, p.longitude), widget.layer)),
      onCameraMove: (pos) {
        _zoom = pos.zoom;
        _camera = pos;
      },
      onCameraIdle: _onCameraIdle,
      onTap: regions == null
          ? null
          : (p) {
              final shown = (p.latitude, p.longitude);
              final wgs = widget.layer == MapLayer.normal ? wgsOf(shown) : shown;
              final name = regions.provinceAt(wgs);
              widget.onRegionTap?.call((name == null || name == _selected) ? null : name);
            },
    );
  }
}
