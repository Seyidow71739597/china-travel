import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart' as ll;

import '../../models/leg.dart';
import '../../services/china_regions.dart';
import '../theme.dart';
import 'map_anim.dart';
import 'map_points.dart';
import 'map_style.dart';
import 'region_style.dart';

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
    this.focusZoom = 15,
    this.bottomPadding = 0,
    this.fitRequest = 0,
    this.initialCenter,
    this.initialZoom,
    this.regions,
    this.selectedRegion,
    this.onRegionTap,
    this.resetRequest = 0,
    this.myLocation,
  });

  final List<MapPin> pins;
  final List<MapLine> lines;
  final LatLng? focus;

  /// [focus] noktasına bu yakınlıkla gidilir (yer 15, şehir 11, eyalet 6).
  final double focusZoom;
  final double bottomPadding;

  /// Her artışta bütün işaretler ekrana sığdırılır («Bütin ugry görkez»).
  final int fitRequest;

  /// Verilirse harita doğrudan burada açılır (küçük haritada zıplama ve yarım kalan karolar olmasın).
  final LatLng? initialCenter;
  final double? initialZoom;

  /// Çin sınırı ve eyaletler; null ise çizilmez (küçük harita).
  final ChinaRegions? regions;

  /// Seçili eyalet (İngilizce adı); seçimi üst ekran tutar.
  final String? selectedRegion;

  /// Eyalete dokununca adı; seçili eyalete ya da Çin dışına dokununca null.
  final ValueChanged<String?>? onRegionTap;

  /// Her artışta Çin'in tamamı ekrana sığdırılır.
  final int resetRequest;

  /// Telefonun konumu (GCJ-02); mavi nokta.
  final LatLng? myLocation;
  final void Function(LatLng gcj) onLongPress;
  final void Function(String id) onPinTap;

  @override
  State<OsmMapView> createState() => _OsmMapViewState();
}

class _OsmMapViewState extends State<OsmMapView> with TickerProviderStateMixin {
  // Ölçülü animasyonlar: sınır bir kez çizilir, rota değişince çizilir, konumda birkaç nabız.
  late final _intro = AnimationController(vsync: this, duration: kIntroDuration, value: 1);
  late final _route = AnimationController(vsync: this, duration: kRouteDrawDuration, value: 1);
  late final _pulse = AnimationController(vsync: this, duration: kPulseDuration);
  bool _reduce = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reduce = reduceMotionOf(context);
    _maybeIntro();
    if (widget.myLocation != null && !_pulse.isAnimating && _pulse.value == 0) _startPulse();
  }

  @override
  void dispose() {
    _intro.dispose();
    _route.dispose();
    _pulse.dispose();
    super.dispose();
  }

  /// Sınır çizimi: bölgeler ilk kez geldiğinde, uygulama açıkken yalnız bir kez.
  void _maybeIntro() {
    if (outlineIntroPlayed || widget.regions == null) return;
    outlineIntroPlayed = true;
    if (!_reduce) _intro.forward(from: 0);
  }

  void _startPulse() {
    if (_reduce) return;
    _pulse.repeat(count: kPulseCount).whenComplete(() {
      if (mounted) setState(() => _pulse.value = 0);
    });
  }

  static String _linesSig(List<MapLine> lines) =>
      lines.map((l) => '${l.points.length}:${l.points.isEmpty ? '' : l.points.last}').join('|');

  final _map = MapController();
  bool _ready = false;
  String _fitSig = '';

  // Bölge verisi WGS-84; OSM karoları da WGS-84, dönüşüm yok. Bir kez çevrilir.
  ChinaRegions? _regionsFor;
  List<List<ll.LatLng>> _outline = const [];
  List<List<ll.LatLng>> _provinceRings = const [];

  static List<ll.LatLng> _ll(List<LatLng> ring) => [for (final p in ring) ll.LatLng(p.$1, p.$2)];

  String? get _selected => widget.selectedRegion;

  void _onMapTap(ll.LatLng p) {
    final name = widget.regions?.provinceAt((p.latitude, p.longitude));
    widget.onRegionTap?.call((name == null || name == _selected) ? null : name);
  }

  /// Seçili eyaletin [t] (0..1) kadar büyümüş halkaları.
  List<List<ll.LatLng>> _selectedRings(double t) {
    final p = _selected == null ? null : widget.regions?.byName(_selected!);
    if (p == null) return const [];
    final f = 1 + (kSelectedScale - 1) * t;
    return [for (final ring in p.rings) _ll(scaleRing(ring, p.label, f))];
  }

  Widget _selection() => TweenAnimationBuilder<double>(
        key: ValueKey(_selected),
        tween: Tween(begin: 0, end: 1),
        duration: kSelectAnimation,
        curve: Curves.easeOutCubic,
        builder: (context, t, _) {
          final rings = _selectedRings(t);
          if (rings.isEmpty) return const SizedBox.shrink();
          final dim = t >= 1 ? kSelectedDim : kSelectedDim.withValues(alpha: kSelectedDim.a * t.clamp(0, 1));
          return Stack(children: [
            PolygonLayer(invertedFill: dim, polygons: [for (final r in rings) Polygon(points: r)]),
            PolygonLayer(polygons: [
              for (final r in rings)
                Polygon(points: r, color: kSelectedFill, borderColor: kSelectedBorder, borderStrokeWidth: 2.5),
            ]),
          ]);
        },
      );

  void _prepareRegions() {
    final r = widget.regions;
    if (identical(r, _regionsFor)) return;
    _regionsFor = r;
    _outline = r == null ? const [] : [for (final ring in r.outline) _ll(ring)];
    _provinceRings = r == null
        ? const []
        : [
            for (final p in r.provinces)
              for (final ring in p.rings) _ll(ring)
          ];
  }

  static ll.LatLng _shown(LatLng gcj) {
    final w = wgsOf(gcj);
    return ll.LatLng(w.$1, w.$2);
  }

  @override
  void didUpdateWidget(OsmMapView old) {
    super.didUpdateWidget(old);
    _maybeIntro();
    if (widget.lines.isNotEmpty && _linesSig(widget.lines) != _linesSig(old.lines) && !_reduce) {
      _route.forward(from: 0);
    }
    if (widget.myLocation != null && widget.myLocation != old.myLocation) _startPulse();
    _fit(force: widget.fitRequest != old.fitRequest);
    if (_ready && widget.resetRequest != old.resetRequest) _fitChina();
    if (_ready && widget.focus != null && widget.focus != old.focus) {
      _map.move(_shown(widget.focus!), widget.focusZoom);
    }
  }

  void _fitChina() => _map.fitCamera(CameraFit.bounds(
        bounds: LatLngBounds(
          ll.LatLng(kChinaSouthWest.$1, kChinaSouthWest.$2),
          ll.LatLng(kChinaNorthEast.$1, kChinaNorthEast.$2),
        ),
        padding: EdgeInsets.fromLTRB(16, kMapTopInset, 16, widget.bottomPadding + 16),
      ));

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
        padding: EdgeInsets.fromLTRB(48, kMapTopInset, 48, widget.bottomPadding + 32),
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    _prepareRegions();
    final regions = widget.regions;
    return FlutterMap(
      mapController: _map,
      options: MapOptions(
        initialCenter:
            widget.initialCenter == null ? ll.LatLng(kChinaCenter.$1, kChinaCenter.$2) : _shown(widget.initialCenter!),
        initialZoom: widget.initialZoom ?? kMinZoom,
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
        onTap: regions == null ? null : (_, p) => _onMapTap(p),
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.travelplanner.travel_planner',
        ),
        if (regions != null) ...[
          // Çin çokgenlerinin dışı soluk boyanır (invertedFill); içleri boyanmaz.
          PolygonLayer(
              invertedFill: kOutsideMask,
              polygons: [for (final ring in _outline) Polygon(points: ring, color: kChinaTint)]),
          AnimatedBuilder(
            animation: _intro,
            builder: (context, _) {
              final zoom = MapCamera.of(context).zoom;
              final country = detailFor(zoom) == MapDetail.country;
              final outline = [for (final ring in _outline) partialPath(ring, _intro.value)];
              return PolylineLayer(polylines: [
                // Çok yakında sadeleştirilmiş eyalet çizgisi yanlış yerden geçebilir: gizli.
                if (zoom < kRoadLabelZoom)
                  for (final ring in _provinceRings)
                    Polyline(points: ring, color: kProvinceColor, strokeWidth: kProvinceWidth),
                for (final ring in outline)
                  if (ring.isNotEmpty) Polyline(points: ring, color: kOutlineHalo, strokeWidth: kOutlineHaloWidth),
                for (final ring in outline)
                  if (ring.isNotEmpty)
                    Polyline(
                      points: ring,
                      color: kOutlineColor,
                      strokeWidth: kOutlineWidth,
                      pattern: country ? StrokePattern.dashed(segments: const [14, 7]) : const StrokePattern.solid(),
                    ),
              ]);
            },
          ),
          if (_selected != null) _selection(),
          Builder(builder: (context) {
            final zoom = MapCamera.of(context).zoom;
            return IgnorePointer(
              child: MarkerLayer(markers: [
                for (final l in pickMapLabels(regions, zoom))
                  Marker(
                    point: ll.LatLng(l.point.$1, l.point.$2),
                    width: labelWidth(l.name, l.kind),
                    height: 18,
                    // Şehirde nokta tam konumda dursun.
                    alignment:
                        l.kind == LabelKind.city ? Alignment(1 - 14 / labelWidth(l.name, l.kind), 0) : Alignment.center,
                    child: FadeInOnce(
                      key: ValueKey('${l.kind.name}-${l.name}'),
                      duration: _reduce ? Duration.zero : kLabelFade,
                      child: l.kind == LabelKind.city
                          ? Row(children: [
                              Container(
                                width: 8,
                                height: 8,
                                margin: const EdgeInsets.only(left: 3, right: 5),
                                decoration: BoxDecoration(
                                  color: kCityDot,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white, width: 1.4),
                                ),
                              ),
                              Flexible(child: Text(l.name, maxLines: 1, style: kCityLabelStyle)),
                            ])
                          : Center(child: Text(l.name, maxLines: 1, style: kRegionLabelStyle)),
                    ),
                  ),
              ]),
            );
          }),
        ],
        AnimatedBuilder(
          animation: _route,
          builder: (context, _) {
            final shown = [
              for (final line in widget.lines) partialPath([for (final p in line.points) _shown(p)], _route.value)
            ];
            return PolylineLayer(polylines: [
              // beyaz alt çizgi: rota her zeminde okunsun
              for (final pts in shown)
                if (pts.isNotEmpty) Polyline(points: pts, color: Colors.white, strokeWidth: 7),
              for (var i = 0; i < shown.length; i++)
                if (shown[i].isNotEmpty)
                  Polyline(
                    points: shown[i],
                    color: kBlue,
                    strokeWidth: 4,
                    pattern: widget.lines[i].estimated
                        ? StrokePattern.dashed(segments: const [14, 8])
                        : const StrokePattern.solid(),
                  ),
            ]);
          },
        ),
        MarkerLayer(markers: [
          if (widget.myLocation != null && _pulse.isAnimating)
            Marker(
              point: _shown(widget.myLocation!),
              width: 66,
              height: 66,
              child: IgnorePointer(
                child: AnimatedBuilder(
                  key: const ValueKey('my-location-pulse'),
                  animation: _pulse,
                  builder: (context, _) => Center(
                    child: Container(
                      width: 22 + 44 * _pulse.value,
                      height: 22 + 44 * _pulse.value,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: kMyLocationColor.withValues(alpha: 0.35 * (1 - _pulse.value)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          if (widget.myLocation != null)
            Marker(
              point: _shown(widget.myLocation!),
              width: 22,
              height: 22,
              child: Container(
                key: const ValueKey('my-location-dot'),
                decoration: BoxDecoration(
                  color: kMyLocationColor,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 3),
                  boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                ),
              ),
            ),
          for (final p in widget.pins)
            Marker(
              point: _shown(p.point),
              width: 34,
              height: 34,
              child: FadeInOnce(
                key: ValueKey('pin-${p.id}'),
                duration: _reduce ? Duration.zero : kLabelFade,
                child: Opacity(
                  opacity: p.dimmed ? kDimmedPinAlpha : 1,
                  child: GestureDetector(
                    onTap: p.isStart ? null : () => widget.onPinTap(p.id),
                    child: Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.isStart ? kBlue : (p.done ? kGrey : (p.isEnd ? kEndColor : kNavy)),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2.5),
                        boxShadow: const [BoxShadow(color: Colors.black26, blurRadius: 4)],
                      ),
                      child: p.label != null
                          ? Text(p.label!,
                              style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w700))
                          : p.image != null
                              ? Container(
                                  width: 26,
                                  height: 26,
                                  padding: const EdgeInsets.all(3),
                                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                  child: ClipOval(
                                    child: Image.memory(p.image!,
                                        key: ValueKey('pin-img-${p.id}'),
                                        fit: BoxFit.contain,
                                        gaplessPlayback: true,
                                        errorBuilder: (_, __, ___) => Icon(p.icon, size: 15, color: kNavy)),
                                  ),
                                )
                              : Icon(p.icon, size: 17, color: Colors.white),
                    ),
                  ),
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
