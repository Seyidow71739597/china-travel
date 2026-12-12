import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:pointer_interceptor/pointer_interceptor.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/category.dart';
import '../../models/leg.dart';
import '../../models/map_layer.dart';
import '../../models/place.dart';
import '../../models/plan.dart';
import '../../models/plan_codes.dart';
import '../../services/map_search.dart';
import '../../state/app_controller.dart';
import '../category_tile.dart';
import '../labels.dart';
import '../map/google_map_view.dart';
import '../map/map_points.dart';
import '../map/osm_map_view.dart';
import '../panels/add_place_sheet.dart';
import '../panels/map_pick_page.dart';
import '../panels/place_detail_sheet.dart';
import '../settings/settings_screen.dart';
import '../setup/trip_setup_screen.dart';
import '../theme.dart';
import 'plan_timeline.dart';
import 'route_success.dart';
import 'stop_row.dart';

/// Tam ekran Google haritası + altta sürüklenebilir yer listesi.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.promptSetup = false});

  /// Açılış perdesi kalkınca, kurulum yapılmamışsa «Syýahatyň başlangyjy» açılır.
  final bool promptSetup;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  LatLng? _focus;

  /// «Kartada görkez»: havalimanı → ilk hedef çizgisi.
  bool _showArrival = false;

  /// Haritada dokunulan işaret (kısa bilgi kartı); null = kart kapalı.
  String? _pinId;

  /// «Bütin ugry görkez» her basışta artar.
  int _fitRequest = 0;

  /// [_focus] noktasına gidilen yakınlık: yer 15, şehir 11, eyalet 6.
  double _focusZoom = 15;

  /// Üst çubuktaki arama (eyalet, şehir, kayıtlı yer).
  final _search = TextEditingController();
  final _searchFocus = FocusNode();
  String _query = '';

  void _pickHit(MapSearchHit h) {
    _search.clear();
    _searchFocus.unfocus();
    setState(() => _query = '');
    switch (h.kind) {
      case MapHitKind.place:
        _tapPin(h.id);
      case MapHitKind.province:
        _showRegion(h.id);
        setState(() {
          _focusZoom = 6;
          _focus = h.point;
        });
      case MapHitKind.city:
        setState(() {
          _region = null;
          _pinId = null;
          _focusZoom = 11;
          _focus = h.point;
        });
    }
  }

  /// Seçili eyalet (İngilizce adı) ve paneldeki yer listesi açık mı.
  String? _region;
  bool _regionList = false;

  /// Kategori filtresi: boşsa hepsi normal; doluysa diğerleri soluk.
  final Set<PlaceCategory> _cats = {};

  /// «Bütin Hytaý» ve pusula basışları; haritanın dönüş açısı (yalnız Google).
  int _resetRequest = 0;
  int _northRequest = 0;
  double _bearing = 0;

  final _sheet = DraggableScrollableController();

  /// Alt panel açık mı; kapalıyken yalnız küçük ok sekmesi görünür.
  bool _sheetOpen = false;
  static const _openSize = 0.62;

  /// Kapalı panelde haritanın altında bırakılan pay (ok sekmesi).
  static const _closedPx = 44.0;

  @override
  void dispose() {
    _search.dispose();
    _searchFocus.dispose();
    _sheet.removeListener(_onSheetSize);
    _sheet.dispose();
    super.dispose();
  }

  /// Panel açılış animasyonunda 0'dan başlar; kapanma kontrolü ancak açıldıktan sonra.
  bool _sheetShown = false;

  /// Aşağı sürüklenip neredeyse kapanınca panel kapanır.
  void _onSheetSize() {
    if (!_sheetOpen || !_sheet.isAttached) return;
    if (_sheet.size >= 0.1) _sheetShown = true;
    if (_sheetShown && _sheet.size < 0.06) setState(() => _sheetOpen = false);
  }

  void _openSheet() {
    _sheetShown = false;
    setState(() => _sheetOpen = true);
    if (_sheet.isAttached) {
      // hafif yay; «animasyonları azalt» açıksa kısa ve düz
      final reduce = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
      _sheet.animateTo(_openSize,
          duration: Duration(milliseconds: reduce ? 1 : 420), curve: reduce ? Curves.linear : Curves.easeOutBack);
    }
  }

  void _closeSheet() {
    setState(() => _sheetOpen = false);
    if (_sheet.isAttached) {
      _sheet.animateTo(0, duration: const Duration(milliseconds: 260), curve: Curves.easeInCubic);
    }
  }

  /// Rota hesaplanınca sonuç görünsün diye panel açık ve yeterince büyük olur.
  void _expandSheet() {
    if (_sheet.isAttached && _sheet.size < _openSize) {
      _sheet.animateTo(_openSize, duration: const Duration(milliseconds: 320), curve: Curves.easeOutCubic);
    }
  }

  void _tapPin(String id) {
    final p = context.read<AppController>().placeById(id);
    if (p == null) return;
    setState(() {
      _pinId = id;
      _region = null;
      _focusZoom = 15;
      _focus = (p.lat, p.lng);
    });
  }

  void _closePin() => setState(() => _pinId = null);

  void _fitAll() => setState(() {
        _pinId = null;
        _fitRequest++;
      });

  /// Açılış perdesinin kalkma süresi (SplashGate çıkış animasyonu).
  static const _splashLeave = Duration(milliseconds: 900);

  @override
  void initState() {
    super.initState();
    _sheet.addListener(_onSheetSize);
    if (widget.promptSetup) {
      Future<void>.delayed(_splashLeave, () {
        if (!mounted || !context.read<AppController>().needsSetup) return;
        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const TripSetupScreen(firstRun: true)));
      });
    }
  }

  void _toggleArrival() {
    final a = context.read<AppController>().trip.arrival;
    setState(() {
      _showArrival = !_showArrival;
      if (_showArrival && a != null) _focus = a;
    });
  }

  void _openPlace(String id) {
    final p = context.read<AppController>().placeById(id);
    if (p == null) return;
    setState(() {
      _focusZoom = 15;
      _focus = (p.lat, p.lng);
    });
    showPlaceDetail(context, id);
  }

  /// Eyalete dokununca alt bilgi paneli; null = kapat.
  void _showRegion(String? name) => setState(() {
        _region = name;
        _regionList = false;
        if (name != null) _pinId = null;
      });

  void _toggleCategory(PlaceCategory cat) => setState(() => _cats.contains(cat) ? _cats.remove(cat) : _cats.add(cat));

  bool _dim(PlaceCategory cat) => _cats.isNotEmpty && !_cats.contains(cat);

  Future<void> _locate() async {
    final c = context.read<AppController>();
    if (!c.locationExplained) {
      await _explainLocation(context);
      await c.markLocationExplained();
    }
    final p = await c.locateMe();
    if (!mounted) return;
    if (p == null) {
      final l = AppLocalizations.of(context)!;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.locationUnavailable)));
      return;
    }
    setState(() {
      _focusZoom = 15;
      _focus = p;
    });
  }

  void _openSettings() => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const SettingsScreen()));

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final plan = c.plan;
    // Plan tek liste olarak gösterilir (günlere bölme yok).
    final stops = plan == null ? const <PlannedStop>[] : plan.days.expand((d) => d.stops).toList();

    final pins = <MapPin>[];
    final lines = <MapLine>[];
    if (stops.isNotEmpty) {
      if (plan!.start != null) {
        final fromAirport = plan.warnings.contains(PlanWarning.startAirport);
        final manual = c.trip.manualStart != null && plan.start == c.trip.manualStart;
        pins.add(MapPin(
            id: '__start',
            point: plan.start!,
            icon: manual ? LucideIcons.mapPin : (fromAirport ? LucideIcons.planeLanding : LucideIcons.locateFixed),
            isStart: true));
      }
      for (final (i, s) in stops.indexed) {
        final p = c.placeById(s.placeId);
        if (p == null) continue;
        pins.add(MapPin(
            id: p.id,
            point: (p.lat, p.lng),
            icon: categoryIcon(p.category),
            label: '${i + 1}',
            done: p.visited,
            dimmed: _dim(p.category),
            isEnd: i == stops.length - 1 && stops.length > 1));
        if (s.legFromPrev.polyline.length > 1) {
          lines.add(MapLine(s.legFromPrev.polyline, estimated: s.legFromPrev.estimated));
        }
      }
      final planned = {for (final s in stops) s.placeId};
      for (final p in c.places.where((p) => p.visited && !planned.contains(p.id))) {
        pins.add(MapPin(
            id: p.id,
            point: (p.lat, p.lng),
            icon: categoryIcon(p.category),
            image: c.placeIcon(p.id),
            done: true,
            dimmed: _dim(p.category)));
      }
    } else {
      for (final p in c.places) {
        pins.add(MapPin(
            id: p.id,
            point: (p.lat, p.lng),
            icon: categoryIcon(p.category),
            image: c.placeIcon(p.id),
            done: p.visited,
            dimmed: _dim(p.category)));
      }
    }

    final arrival = c.trip.arrival;
    final first = c.firstDestination;
    if (_showArrival && arrival != null && first != null) {
      pins.add(MapPin(id: '__airport', point: arrival, icon: LucideIcons.planeLanding, isStart: true));
      if (!pins.any((p) => p.id == first.id)) {
        pins.add(MapPin(
            id: first.id,
            point: (first.lat, first.lng),
            icon: categoryIcon(first.category),
            image: c.placeIcon(first.id)));
      }
      final leg = c.arrivalLeg;
      lines.add(MapLine(leg != null && leg.polyline.length > 1 ? leg.polyline : [arrival, (first.lat, first.lng)],
          estimated: leg?.estimated ?? true));
    }

    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      body: Stack(children: [
        Positioned.fill(
          child: c.hasApiKey
              ? GoogleMapView(
                  pins: pins,
                  lines: lines,
                  layer: c.mapLayer,
                  focus: _focus,
                  focusZoom: _focusZoom,
                  bottomPadding: _sheetOpen ? size.height * _openSize : _closedPx,
                  onPinTap: _tapPin,
                  fitRequest: _fitRequest,
                  onLongPress: (p) => showAddPlace(context, at: p),
                  regions: c.regions,
                  selectedRegion: _region,
                  onRegionTap: _showRegion,
                  resetRequest: _resetRequest,
                  northRequest: _northRequest,
                  onBearing: (b) => setState(() => _bearing = b),
                  myLocation: c.myLocation,
                )
              : OsmMapView(
                  pins: pins,
                  lines: lines,
                  focus: _focus,
                  focusZoom: _focusZoom,
                  bottomPadding: _sheetOpen ? size.height * _openSize : _closedPx,
                  onPinTap: _tapPin,
                  fitRequest: _fitRequest,
                  onLongPress: (p) => showAddPlace(context, at: p),
                  regions: c.regions,
                  selectedRegion: _region,
                  onRegionTap: _showRegion,
                  resetRequest: _resetRequest,
                  myLocation: c.myLocation,
                ),
        ),
        SafeArea(
          child: Column(children: [
            _TopBar(
              title: l.appTitle,
              showLayer: c.hasApiKey,
              layer: c.mapLayer,
              onLayer: c.setMapLayer,
              onSettings: _openSettings,
              search: _search,
              searchFocus: _searchFocus,
              onQuery: (q) => setState(() => _query = q),
            )
                .animate()
                .fadeIn(delay: 150.ms, duration: 450.ms)
                .slideY(begin: -0.6, curve: Curves.easeOutCubic, duration: 550.ms),
            if (c.online == false)
              _OfflineBanner(text: c.hasApiKey ? l.noConnection : l.noConnectionNav, onRetry: c.checkOnline),
            if (_query.trim().isNotEmpty)
              _SearchResults(
                hits: searchMap(_query, places: c.places, regions: c.regions),
                onPick: _pickHit,
              )
            else
              _CategoryFilter(selected: _cats, onToggle: _toggleCategory),
            if (_pinId != null && c.placeById(_pinId!) != null)
              _PinCard(
                key: ValueKey('pin-card-$_pinId'),
                place: c.placeById(_pinId!)!,
                stops: stops,
                onClose: _closePin,
                onDetails: () {
                  final id = _pinId!;
                  _closePin();
                  showPlaceDetail(context, id);
                },
              ),
          ]),
        ),
        // Sağda, dikeyde ortanın biraz altında: üstte filtreler, altta eyalet paneli.
        Align(
          alignment: const Alignment(1, 0.3),
          child: Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _MapControls(
              showCompass: _bearing.abs() > 0.5,
              bearing: _bearing,
              showFitAll: pins.length > 1,
              onCompass: () => setState(() => _northRequest++),
              onFitAll: _fitAll,
              onResetChina: () => setState(() {
                _pinId = null;
                _resetRequest++;
              }),
              onLocate: _locate,
            ),
          ),
        ),
        if (_region != null && !_sheetOpen)
          Positioned(
            left: 0,
            right: 0,
            bottom: _closedPx + 4,
            child: SafeArea(
              top: false,
              child: _RegionCard(
                key: ValueKey('region-card-$_region'),
                name: _region!,
                places: c.placesInProvince(_region!),
                listOpen: _regionList,
                onToggleList: () => setState(() => _regionList = !_regionList),
                onClose: () => _showRegion(null),
                onPlace: (id) {
                  _showRegion(null);
                  _tapPin(id);
                },
              ),
            ),
          ),
        // Panel hep ağaçta; kapalıyken boyu 0 ve üstünde ok sekmesi.
        DraggableScrollableSheet(
          controller: _sheet,
          initialChildSize: 0.0,
          minChildSize: 0.0,
          maxChildSize: 0.92,
          builder: (context, scroll) => _Sheet(
            scroll: scroll,
            onToggle: _closeSheet,
            onPlanned: _expandSheet,
            plan: plan,
            stops: stops,
            onAdd: () => showAddPlace(context),
            onOpen: _openPlace,
            onShowArrival: _toggleArrival,
          ),
        ),
        if (!_sheetOpen)
          Align(
            alignment: Alignment.bottomCenter,
            child: _SheetTab(
              onTap: _openSheet,
              summary: c.places.isEmpty
                  ? null
                  : l.sheetSummary(c.places.where((p) => !p.visited).length, c.places.where((p) => p.visited).length),
            ),
          ),
      ]),
    );
  }
}

/// Yüzen yarı saydam beyaz çubuk: simge, başlık, harita türü, ayarlar; altında kısa arama alanı.
class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.showLayer,
    required this.layer,
    required this.onLayer,
    required this.onSettings,
    required this.search,
    required this.searchFocus,
    required this.onQuery,
  });

  final String title;
  final bool showLayer;
  final MapLayer layer;
  final ValueChanged<MapLayer> onLayer;
  final VoidCallback onSettings;
  final TextEditingController search;
  final FocusNode searchFocus;
  final ValueChanged<String> onQuery;

  // web: Google haritası tıklamayı alttan da yakalamasın
  @override
  Widget build(BuildContext context) => PointerInterceptor(child: _build(context));

  Widget _build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Material(
        color: Colors.white.withValues(alpha: 0.92),
        elevation: 3,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 4, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Image.asset('assets/icon/app_icon.png', width: 30, height: 30),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              ),
              if (showLayer)
                SegmentedButton<MapLayer>(
                  showSelectedIcon: false,
                  style: const ButtonStyle(
                    visualDensity: VisualDensity(horizontal: -3, vertical: -3),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  segments: [
                    ButtonSegment(value: MapLayer.normal, label: Text(l.mapNormal)),
                    ButtonSegment(value: MapLayer.satellite, label: Text(l.mapSatellite)),
                  ],
                  selected: {layer},
                  onSelectionChanged: (s) => onLayer(s.first),
                ),
              IconButton(
                key: const ValueKey('open-settings'),
                visualDensity: VisualDensity.compact,
                icon: const Icon(LucideIcons.settings, color: kText, size: 20),
                onPressed: onSettings,
              ),
            ]),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(right: 4),
              child: SizedBox(
                height: 38,
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: search,
                  builder: (context, value, _) => TextField(
                    key: const ValueKey('map-search'),
                    controller: search,
                    focusNode: searchFocus,
                    onChanged: onQuery,
                    textInputAction: TextInputAction.search,
                    style: const TextStyle(fontSize: 14),
                    decoration: InputDecoration(
                      isDense: true,
                      hintText: l.mapSearchHint,
                      filled: true,
                      fillColor: const Color(0xFFF1F4F8),
                      contentPadding: EdgeInsets.zero,
                      prefixIcon: const Icon(LucideIcons.search, size: 18, color: kGrey),
                      suffixIcon: value.text.isEmpty
                          ? null
                          : IconButton(
                              key: const ValueKey('map-search-clear'),
                              icon: const Icon(LucideIcons.x, size: 16, color: kGrey),
                              onPressed: () {
                                search.clear();
                                onQuery('');
                              },
                            ),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Arama sonuçları (üst çubuğun altında, filtre satırının yerine).
class _SearchResults extends StatelessWidget {
  const _SearchResults({required this.hits, required this.onPick});

  final List<MapSearchHit> hits;
  final ValueChanged<MapSearchHit> onPick;

  // web: Google haritası tıklamayı alttan da yakalamasın
  @override
  Widget build(BuildContext context) => PointerInterceptor(child: _build(context));

  Widget _build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      child: Material(
        color: Colors.white,
        elevation: 4,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(kCardRadius),
        clipBehavior: Clip.antiAlias,
        child: hits.isEmpty
            ? Padding(
                padding: const EdgeInsets.all(16),
                child: Text(l.notFound, style: const TextStyle(color: kGrey)),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 320),
                child: ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: [
                  for (final h in hits)
                    ListTile(
                      key: ValueKey('search-hit-${h.kind.name}-${h.id}'),
                      dense: true,
                      leading: Icon(
                        switch (h.kind) {
                          MapHitKind.place => LucideIcons.mapPin,
                          MapHitKind.province => LucideIcons.map,
                          MapHitKind.city => LucideIcons.building,
                        },
                        color: kBlue,
                        size: 20,
                      ),
                      title: Text(h.title.isEmpty ? l.newPlace : h.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(switch (h.kind) {
                        MapHitKind.place => l.hitPlace,
                        MapHitKind.province => l.hitProvince,
                        MapHitKind.city => l.hitCity,
                      }),
                      onTap: () => onPick(h),
                    ),
                ]),
              ),
      ),
    ).animate().fadeIn(duration: 150.ms);
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.text, required this.onRetry});
  final String text;
  final VoidCallback onRetry;

  // web: Google haritası tıklamayı alttan da yakalamasın
  @override
  Widget build(BuildContext context) => PointerInterceptor(child: _build(context));

  Widget _build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Material(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(kButtonRadius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 4, 4),
          child: Row(children: [
            const Icon(LucideIcons.wifiOff, color: Color(0xFFB91C1C), size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(text, style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 13))),
            TextButton(onPressed: onRetry, child: Text(l.retry)),
          ]),
        ),
      ),
    );
  }
}

/// Sola kaydırınca yeri siler; altta «Yzyna al» çıkar.
Widget _swipeToDelete(BuildContext context, Place p, Widget child) {
  final l = AppLocalizations.of(context)!;
  final c = context.read<AppController>();
  return Dismissible(
    key: ValueKey('swipe-${p.id}'),
    direction: DismissDirection.endToStart,
    background: Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 24),
      color: const Color(0xFFFEE2E2),
      child: const Icon(LucideIcons.trash2, color: Color(0xFFB91C1C)),
    ),
    onDismissed: (_) {
      final index = c.places.indexWhere((x) => x.id == p.id);
      final messenger = ScaffoldMessenger.of(context);
      c.removePlace(p.id);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(
          content: Text(l.deleted(p.name.isEmpty ? l.newPlace : p.name)),
          action: SnackBarAction(label: l.undo, onPressed: () => c.restorePlace(p, index)),
        ));
    },
    child: child,
  );
}

class _Sheet extends StatelessWidget {
  const _Sheet({
    required this.scroll,
    required this.plan,
    required this.stops,
    required this.onAdd,
    required this.onOpen,
    required this.onShowArrival,
    required this.onToggle,
    required this.onPlanned,
  });

  final VoidCallback onPlanned;

  /// Rotanın toplam mesafesi ve süresi; hiçbir parça bilinmiyorsa null.
  String? _total(AppLocalizations l, List<PlannedStop> stops) => stops.isEmpty
      ? null
      : legText(
          l,
          Leg(
            durationSec: stops.fold(0, (s, x) => s + x.legFromPrev.durationSec),
            distanceM: stops.fold(0, (s, x) => s + x.legFromPrev.distanceM),
            estimated: stops.any((x) => x.legFromPrev.estimated),
          ));

  /// Konum açıklaması (gerekirse), hesap, panel açılır ve başarı animasyonu.
  Future<void> _plan(BuildContext context, AppController c) async {
    if (!c.locationExplained && c.trip.manualStart == null) {
      await _explainLocation(context);
      await c.markLocationExplained();
    }
    await c.planRoute();
    if (context.mounted && c.lastError == null && c.plan != null) {
      onPlanned();
      showRouteSuccess(context);
    }
  }

  /// Koordinat yazılır (gerekirse sistem sorulur), yer ekleme o noktayla açılır.
  Future<void> _addByCoords(BuildContext context, AppController c) async {
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final text = await showDialog<String>(context: context, builder: (_) => const _CoordsInput());
    if (text == null || !context.mounted) return;
    var loc = await c.parseInput(text);
    if (!context.mounted) return;
    if (loc != null && loc.systemIsGuess) {
      final sys = await askCoordSystem(context);
      if (sys == null || !context.mounted) return;
      loc = loc.withSystem(sys);
    }
    final p = loc == null ? null : await c.placeFromParsed(loc);
    if (!context.mounted) return;
    if (p == null) {
      messenger.showSnackBar(SnackBar(content: Text(l.invalidLink)));
      return;
    }
    await showAddPlace(context, at: (p.lat, p.lng));
  }

  /// Telefonun konumu, haritadan nokta ya da listeden yer; seçilince rota yeniden hesaplanır.
  Future<void> _changeStart(BuildContext context, AppController c) async {
    final l = AppLocalizations.of(context)!;
    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.75),
          child: ListView(shrinkWrap: true, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Text(l.startTitle, style: Theme.of(ctx).textTheme.titleMedium),
            ),
            ListTile(
              key: const ValueKey('start-gps'),
              leading: const Icon(LucideIcons.locateFixed, color: kBlue),
              title: Text(l.startFromGps),
              onTap: () => Navigator.pop(ctx, '__gps'),
            ),
            ListTile(
              key: const ValueKey('start-on-map'),
              leading: const Icon(LucideIcons.mapPinned, color: kBlue),
              title: Text(l.firstOnMap),
              onTap: () => Navigator.pop(ctx, '__map'),
            ),
            const Divider(),
            for (final p in c.places)
              ListTile(
                key: ValueKey('start-place-${p.id}'),
                leading: CategoryTile(category: p.category, size: 40, image: c.placeIcon(p.id)),
                title: Text(p.name.isEmpty ? l.newPlace : p.name),
                subtitle: Text(categoryLabel(l, p.category)),
                onTap: () => Navigator.pop(ctx, p.id),
              ),
          ]),
        ),
      ),
    );
    if (choice == null || !context.mounted) return;
    if (choice == '__gps') {
      await c.clearManualStart();
    } else if (choice == '__map') {
      final at = await pickPointOnMap(context);
      if (at == null || !context.mounted) return;
      await c.setManualStart(at, l.chosenStart);
    } else {
      final p = c.placeById(choice);
      if (p == null) return;
      await c.setManualStart((p.lat, p.lng), p.name.isEmpty ? l.newPlace : p.name);
    }
    if (context.mounted) await _plan(context, c);
  }

  final VoidCallback onShowArrival;

  /// Tutamak ya da özet satırına dokunma: paneli kapat.
  final VoidCallback onToggle;

  final ScrollController scroll;
  final RoutePlan? plan;
  final List<PlannedStop> stops;
  final VoidCallback onAdd;
  final ValueChanged<String> onOpen;

  // web: Google haritası tıklamayı alttan da yakalamasın
  @override
  Widget build(BuildContext context) => PointerInterceptor(child: _build(context));

  Widget _build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final text = Theme.of(context).textTheme;
    final plan = this.plan;

    Widget? timeline;
    final rows = <Widget>[];
    if (stops.isNotEmpty) {
      final items = <TimelineStop>[];
      final sections = plan == null ? const <String, String>{} : stageSections(plan, c.trip);
      for (final (i, st) in stops.indexed) {
        final p = c.placeById(st.placeId);
        if (p == null) continue;
        final prev = i > 0 ? c.placeById(stops[i - 1].placeId) : null;
        items.add(TimelineStop(
          number: i + 1,
          category: p.category,
          image: c.placeIcon(p.id),
          title: p.name.isEmpty ? l.newPlace : p.name,
          subtitle: '${categoryLabel(l, p.category)} · ${reasonText(l, st.reason, prev?.name)}',
          legBefore: legText(l, st.legFromPrev),
          flight: st.legFromPrev.flight,
          section: sections[st.placeId],
          onTap: () => onOpen(p.id),
          onGo: () => c.openNavigation(p),
          id: p.id,
          visited: p.visited,
          onToggleVisited: () => c.toggleVisited(p.id),
          wrap: (child) => _swipeToDelete(context, p, child),
        ));
      }
      timeline = PlanTimeline(
        stops: items,
        goLabel: l.go,
        visitedLabel: l.markVisited,
        startLabel: plan?.start == null
            ? null
            : c.trip.manualStart != null && plan!.start == c.trip.manualStart
                ? (c.trip.manualStartName.isEmpty ? l.chosenStart : c.trip.manualStartName)
                : plan!.warnings.contains(PlanWarning.startAirport)
                    ? (c.trip.arrivalName.isEmpty ? l.airportName : c.trip.arrivalName)
                    : l.yourLocation,
      );
      // Önceki turda gidilip yeni plana girmeyen yerler çizelgenin altında.
      final planned = {for (final s in stops) s.placeId};
      for (final p in c.places.where((p) => p.visited && !planned.contains(p.id))) {
        rows.add(_swipeToDelete(
          context,
          p,
          StopRow(
            category: p.category,
            image: c.placeIcon(p.id),
            title: p.name.isEmpty ? l.newPlace : p.name,
            subtitle: '${categoryLabel(l, p.category)} · ${l.visited}',
            visited: true,
            onTap: () => onOpen(p.id),
          ),
        ));
      }
    } else {
      for (final p in c.places) {
        rows.add(_swipeToDelete(
          context,
          p,
          StopRow(
            category: p.category,
            image: c.placeIcon(p.id),
            title: p.name.isEmpty ? l.newPlace : p.name,
            subtitle: p.visited
                ? '${categoryLabel(l, p.category)} · ${l.visited}'
                : '${categoryLabel(l, p.category)} · ${formatDuration(l, p.visitMinutes * 60)}',
            visited: p.visited,
            onTap: () => onOpen(p.id),
          ),
        ));
      }
    }

    return Material(
      color: Colors.white,
      elevation: 8,
      shadowColor: Colors.black38,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: ListView(
        controller: scroll,
        padding: EdgeInsets.zero,
        children: [
          GestureDetector(
            key: const ValueKey('sheet-handle'),
            behavior: HitTestBehavior.opaque,
            onTap: onToggle,
            child: Column(children: [
              Center(
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 10),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(color: kBorder, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              if (c.places.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(l.placesSummary(c.places.length, c.places.where((p) => p.visited).length),
                        style: text.labelLarge?.copyWith(color: kGrey)),
                  ),
                ),
              if (_total(l, stops) case final total?)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(l.routeTotal(total),
                        key: const ValueKey('route-total'),
                        style: text.labelLarge?.copyWith(color: kBlue, fontWeight: FontWeight.w700)),
                  ),
                ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                child: _ActionButton(
                  icon: LucideIcons.plus,
                  label: l.addPlace,
                  onTap: onAdd,
                ),
              ),
              Expanded(
                child: _ActionButton(
                  key: const ValueKey('add-coords'),
                  icon: LucideIcons.crosshair,
                  label: l.addByCoords,
                  onTap: () => _addByCoords(context, c),
                ),
              ),
              Expanded(
                child: _ActionButton(
                  icon: LucideIcons.route,
                  label: c.planning ? l.planning : l.planRoute,
                  primary: true,
                  busy: c.planning,
                  onTap: c.planning || c.places.isEmpty ? null : () => _plan(context, c),
                ),
              ),
              Expanded(
                child: _ActionButton(
                  icon: LucideIcons.map,
                  label: l.openInGoogleMaps,
                  onTap: plan == null ? null : () => _openMaps(context, c),
                ),
              ),
            ]),
          ),
          if (c.lastError != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Text(errorLabel(l, c.lastError!), style: const TextStyle(color: Color(0xFFB91C1C))),
            ),
          if (plan != null)
            for (final w in plan.warnings)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(children: [
                  const Icon(LucideIcons.info, size: 16, color: Color(0xFFB45309)),
                  const SizedBox(width: 6),
                  Expanded(
                      child: Text(warningLabel(l, w), style: const TextStyle(color: Color(0xFFB45309), fontSize: 12))),
                ]),
              ),
          if (plan != null)
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.only(left: 8, top: 4),
                child: TextButton.icon(
                  key: const ValueKey('start-change'),
                  onPressed: c.planning ? null : () => _changeStart(context, c),
                  icon: const Icon(LucideIcons.mapPinPen, size: 18),
                  label: Text(l.startChange),
                ),
              ),
            ),
          if (c.firstDestination != null && c.trip.arrival != null) _ArrivalCard(onShow: onShowArrival),
          const SizedBox(height: 8),
          if (timeline != null) timeline,
          if (rows.isEmpty && timeline == null)
            Padding(
              padding: const EdgeInsets.all(24),
              child: Text(l.emptyList, textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: kGrey)),
            ),
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(indent: 76),
            rows[i],
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

/// Kapalı alt panel: ortada küçük beyaz sekme ve yukarı ok; dokununca panel açılır.
/// Kapalı panel: tutamak ve kalan / gezilen yer sayısı.
class _SheetTab extends StatelessWidget {
  const _SheetTab({required this.onTap, this.summary});

  final VoidCallback onTap;
  final String? summary;

  // web: Google haritası tıklamayı alttan da yakalamasın
  @override
  Widget build(BuildContext context) => PointerInterceptor(child: _build(context));

  Widget _build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Material(
        key: const ValueKey('sheet-open'),
        color: Colors.white,
        elevation: 6,
        shadowColor: Colors.black38,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
        child: InkWell(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 6),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                width: 32,
                height: 4,
                decoration: BoxDecoration(color: kBorder, borderRadius: BorderRadius.circular(2)),
              ),
              const SizedBox(height: 4),
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(LucideIcons.chevronUp, color: kBlue, size: 18),
                if (summary != null) ...[
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(summary!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: kText)),
                  ),
                ],
              ]),
            ]),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 250.ms).slideY(begin: 0.6, curve: Curves.easeOutCubic, duration: 300.ms);
  }
}

/// Haritada işarete dokununca: kategori, ad, sıra ve neden, «Giňişleýin», «Git».
/// Kategori filtresi: yatay kaydırılan çipler, uygulamanın kategori renkleriyle.
class _CategoryFilter extends StatelessWidget {
  const _CategoryFilter({required this.selected, required this.onToggle});

  final Set<PlaceCategory> selected;
  final ValueChanged<PlaceCategory> onToggle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        children: [
          for (final cat in PlaceCategory.values)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _FilterChip(
                key: ValueKey('filter-cat-${cat.name}'),
                label: categoryLabel(l, cat),
                icon: categoryIcon(cat),
                color: categoryColor(cat),
                selected: selected.contains(cat),
                onTap: () => onToggle(cat),
              ),
            ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip(
      {super.key,
      required this.label,
      required this.icon,
      required this.color,
      required this.selected,
      required this.onTap});

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  // web: Google haritası tıklamayı alttan da yakalamasın
  @override
  Widget build(BuildContext context) => PointerInterceptor(child: _build(context));

  Widget _build(BuildContext context) {
    return Material(
      color: selected ? color : Colors.white.withValues(alpha: 0.94),
      elevation: selected ? 2 : 1,
      shadowColor: Colors.black26,
      shape: const StadiumBorder(),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: AnimatedPadding(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 15, color: selected ? Colors.white : color),
            const SizedBox(width: 5),
            Text(label,
                style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : const Color(0xFF1F2937))),
          ]),
        ),
      ),
    );
  }
}

/// Eyalete dokununca: İngilizce ad, o eyaletteki kayıtlı yer sayısı, istenirse yerlerin listesi.
class _RegionCard extends StatelessWidget {
  const _RegionCard({
    super.key,
    required this.name,
    required this.places,
    required this.listOpen,
    required this.onToggleList,
    required this.onClose,
    required this.onPlace,
  });

  final String name;
  final List<Place> places;
  final bool listOpen;
  final VoidCallback onToggleList;
  final VoidCallback onClose;
  final ValueChanged<String> onPlace;

  // web: Google haritası tıklamayı alttan da yakalamasın
  @override
  Widget build(BuildContext context) => PointerInterceptor(child: _build(context));

  Widget _build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
      child: Material(
        key: const ValueKey('region-card'),
        color: Colors.white,
        elevation: 4,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(kCardRadius),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 4, 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: kBlue.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: const Icon(LucideIcons.map, color: kBlue, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(name, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                  Text(places.isEmpty ? l.regionNoPlaces : l.regionPlaces(places.length),
                      style: text.bodySmall?.copyWith(color: kGrey)),
                ]),
              ),
              IconButton(
                key: const ValueKey('region-card-close'),
                tooltip: l.close,
                onPressed: onClose,
                icon: const Icon(LucideIcons.x, size: 18, color: kGrey),
              ),
            ]),
            if (places.isNotEmpty)
              TextButton.icon(
                key: const ValueKey('region-show-places'),
                onPressed: onToggleList,
                icon: Icon(listOpen ? LucideIcons.chevronUp : LucideIcons.list, size: 18),
                label: Text(listOpen ? l.hidePlaces : l.showPlaces),
              ),
            if (listOpen)
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 220),
                child: ListView(shrinkWrap: true, padding: EdgeInsets.zero, children: [
                  for (final p in places)
                    ListTile(
                      key: ValueKey('region-place-${p.id}'),
                      dense: true,
                      contentPadding: const EdgeInsets.only(right: 8),
                      leading: CategoryTile(
                          category: p.category,
                          size: 32,
                          muted: p.visited,
                          image: context.read<AppController>().placeIcon(p.id)),
                      title: Text(p.name.isEmpty ? l.newPlace : p.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                      subtitle: Text(categoryLabel(l, p.category)),
                      onTap: () => onPlace(p.id),
                    ),
                ]),
              ),
          ]),
        ),
      ),
    ).animate().fadeIn(duration: 200.ms).slideY(begin: 0.25, curve: Curves.easeOutCubic, duration: 240.ms);
  }
}

/// Sağda dikey harita kontrolleri: pusula (döndürülünce), bütün rota, bütün Çin, konum.
class _MapControls extends StatelessWidget {
  const _MapControls({
    required this.showCompass,
    required this.bearing,
    required this.showFitAll,
    required this.onCompass,
    required this.onFitAll,
    required this.onResetChina,
    required this.onLocate,
  });

  final bool showCompass;
  final double bearing;
  final bool showFitAll;
  final VoidCallback onCompass;
  final VoidCallback onFitAll;
  final VoidCallback onResetChina;
  final VoidCallback onLocate;

  // web: Google haritası tıklamayı alttan da yakalamasın
  @override
  Widget build(BuildContext context) => PointerInterceptor(child: _build(context));

  Widget _build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    Widget button(String key, String tip, Widget icon, VoidCallback onTap) => Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Tooltip(
            message: tip,
            child: Material(
              key: ValueKey(key),
              color: Colors.white,
              elevation: 3,
              shadowColor: Colors.black26,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: onTap,
                child: SizedBox(width: 44, height: 44, child: Center(child: icon)),
              ),
            ),
          ),
        );
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (showCompass)
        button(
          'map-compass',
          l.compassNorth,
          Transform.rotate(
            angle: -bearing * 3.141592653589793 / 180,
            child: const Icon(LucideIcons.navigation2, color: kBlue, size: 20),
          ),
          onCompass,
        ).animate().fadeIn(duration: 200.ms),
      if (showFitAll)
        button('fit-all', l.showWholeRoute, const Icon(LucideIcons.scanSearch, color: kBlue, size: 20), onFitAll),
      button('map-reset-china', l.wholeChina, const Icon(LucideIcons.maximize, color: kBlue, size: 20), onResetChina),
      button('map-locate', l.myLocationBtn, const Icon(LucideIcons.locateFixed, color: kBlue, size: 20), onLocate),
    ]);
  }
}

class _PinCard extends StatelessWidget {
  const _PinCard({super.key, required this.place, required this.stops, required this.onClose, required this.onDetails});

  final Place place;
  final List<PlannedStop> stops;
  final VoidCallback onClose;
  final VoidCallback onDetails;

  // web: Google haritası tıklamayı alttan da yakalamasın
  @override
  Widget build(BuildContext context) => PointerInterceptor(child: _build(context));

  Widget _build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.read<AppController>();
    final text = Theme.of(context).textTheme;
    final i = stops.indexWhere((s) => s.placeId == place.id);
    final stop = i < 0 ? null : stops[i];
    final prev = i > 0 ? c.placeById(stops[i - 1].placeId) : null;
    final leg = stop == null ? null : legText(l, stop.legFromPrev);
    final info = [
      categoryLabel(l, place.category),
      if (place.visited) l.visited else if (stop != null) reasonText(l, stop.reason, prev?.name),
    ].join(' · ');
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
      child: Material(
        key: const ValueKey('pin-card'),
        color: Colors.white,
        elevation: 4,
        shadowColor: Colors.black26,
        borderRadius: BorderRadius.circular(kCardRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(kCardRadius),
          onTap: onDetails,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 4, 8),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Stack(clipBehavior: Clip.none, children: [
                  CategoryTile(category: place.category, size: 44, muted: place.visited, image: c.placeIcon(place.id)),
                  if (stop != null)
                    Positioned(
                      right: -4,
                      top: -4,
                      child: Container(
                        width: 20,
                        height: 20,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                            color: kNavy, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)),
                        child: Text('${i + 1}',
                            style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                      ),
                    ),
                ]),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(place.name.isEmpty ? l.newPlace : place.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    Text(info,
                        maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodySmall?.copyWith(color: kGrey)),
                    if (leg != null) Text(leg, style: text.bodySmall?.copyWith(color: kBlue)),
                  ]),
                ),
                IconButton(
                  key: const ValueKey('pin-card-close'),
                  tooltip: l.close,
                  onPressed: onClose,
                  icon: const Icon(LucideIcons.x, size: 18, color: kGrey),
                ),
              ]),
              Wrap(children: [
                TextButton.icon(
                  key: const ValueKey('pin-card-details'),
                  onPressed: onDetails,
                  icon: const Icon(LucideIcons.info, size: 18),
                  label: Text(l.placeDetails),
                ),
                if (!place.visited)
                  TextButton.icon(
                    key: const ValueKey('pin-card-go'),
                    onPressed: () => c.openNavigation(place),
                    icon: const Icon(LucideIcons.navigation, size: 18),
                    label: Text(l.go),
                  ),
              ]),
            ]),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 200.ms).slideY(begin: -0.15, curve: Curves.easeOutCubic, duration: 280.ms);
  }
}

/// İlk konum isteğinden önce: konum ne için gerekli.
Future<void> _explainLocation(BuildContext context) {
  final l = AppLocalizations.of(context)!;
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      key: const ValueKey('location-why'),
      icon: const Icon(LucideIcons.locateFixed, color: kBlue),
      title: Text(l.locationWhyTitle),
      content: Text(l.locationWhy),
      actions: [
        FilledButton(
          key: const ValueKey('location-why-ok'),
          onPressed: () => Navigator.pop(ctx),
          child: Text(l.continueBtn),
        ),
      ],
    ),
  );
}

/// Havalimanı → ilk hedef: mesafe, süre, «Kartada görkez», Google Maps.
class _ArrivalCard extends StatelessWidget {
  const _ArrivalCard({required this.onShow});

  final VoidCallback onShow;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final text = Theme.of(context).textTheme;
    final first = c.firstDestination!;
    final from = c.trip.arrivalCode.isNotEmpty ? c.trip.arrivalCode : c.trip.arrivalName;
    final leg = c.arrivalLeg;
    final url = c.arrivalNavigationUrl();
    return Container(
      key: const ValueKey('arrival-card'),
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(LucideIcons.planeLanding, color: kBlue, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text('$from → ${first.name.isEmpty ? l.newPlace : first.name}',
                style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700), overflow: TextOverflow.ellipsis),
          ),
        ]),
        if (leg != null && legText(l, leg) != null)
          Padding(
            padding: const EdgeInsets.only(left: 28, top: 2),
            child: Text(legText(l, leg)!, style: text.bodySmall?.copyWith(color: kGrey)),
          ),
        Wrap(children: [
          TextButton.icon(
            key: const ValueKey('arrival-show'),
            onPressed: onShow,
            icon: const Icon(LucideIcons.mapPinned, size: 18),
            label: Text(l.showOnMap),
          ),
          TextButton.icon(
            key: const ValueKey('arrival-nav'),
            onPressed: url == null ? null : () => c.openUrl(url),
            icon: const Icon(LucideIcons.navigation, size: 18),
            label: const Text('Google Maps'),
          ),
        ]),
      ]),
    );
  }
}

/// Google Maps: tek bağlantı doğrudan açılır; 9'dan fazla durakta parçalar seçilir.
void _openMaps(BuildContext context, AppController c) {
  final links = c.dayRouteLinks();
  if (links.isEmpty) return;
  if (links.length == 1) {
    c.openUrl(links.first);
    return;
  }
  final l = AppLocalizations.of(context)!;
  showModalBottomSheet<void>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        for (final (i, url) in links.indexed)
          ListTile(
            leading: const Icon(LucideIcons.map, color: kBlue),
            title: Text(l.openInGoogleMapsPart(i + 1)),
            onTap: () {
              Navigator.pop(ctx);
              c.openUrl(url);
            },
          ),
      ]),
    ),
  );
}

/// Dolgulu yuvarlak aksiyon butonu + altında etiket; basınca hafifçe küçülür.
class _ActionButton extends StatefulWidget {
  const _ActionButton(
      {super.key, required this.icon, required this.label, this.onTap, this.primary = false, this.busy = false});

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool primary;
  final bool busy;

  @override
  State<_ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<_ActionButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final bg = !enabled && !widget.busy
        ? const Color(0xFFF3F4F6)
        : widget.primary
            ? kBlue
            : const Color(0xFFDBEAFE);
    final fg = !enabled && !widget.busy ? const Color(0xFF9CA3AF) : (widget.primary ? Colors.white : kBlue);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _down = true) : null,
      onTapCancel: () => setState(() => _down = false),
      onTapUp: enabled ? (_) => setState(() => _down = false) : null,
      onTap: widget.onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: [
          AnimatedScale(
            scale: _down ? 0.9 : 1,
            duration: const Duration(milliseconds: 120),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 58,
              height: 58,
              decoration: BoxDecoration(
                color: bg,
                shape: BoxShape.circle,
                boxShadow: widget.primary && enabled
                    ? [BoxShadow(color: kBlue.withValues(alpha: 0.35), blurRadius: 14, offset: const Offset(0, 6))]
                    : const [],
              ),
              child: widget.busy
                  ? const Padding(
                      padding: EdgeInsets.all(18),
                      child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
                    )
                  : Icon(widget.icon, color: fg, size: 26),
            ),
          ),
          const SizedBox(height: 6),
          Text(widget.label,
              textAlign: TextAlign.center,
              maxLines: 2,
              style: TextStyle(
                  fontSize: 12.5,
                  height: 1.2,
                  fontWeight: FontWeight.w600,
                  color: enabled || widget.busy ? kText : const Color(0xFF9CA3AF))),
        ]),
      ),
    );
  }
}

/// Tek alanlı koordinat penceresi; yazılan metni döndürür.
class _CoordsInput extends StatefulWidget {
  const _CoordsInput();

  @override
  State<_CoordsInput> createState() => _CoordsInputState();
}

class _CoordsInputState extends State<_CoordsInput> {
  final _text = TextEditingController();

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l.addByCoords),
      content: TextField(
        key: const ValueKey('coords-text'),
        controller: _text,
        autofocus: true,
        decoration: InputDecoration(labelText: l.linkHint),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        TextButton(
          key: const ValueKey('coords-ok'),
          onPressed: () => Navigator.pop(context, _text.text.trim()),
          child: Text(l.continueBtn),
        ),
      ],
    );
  }
}
