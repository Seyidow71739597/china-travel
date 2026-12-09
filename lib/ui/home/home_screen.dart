import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/leg.dart';
import '../../models/map_layer.dart';
import '../../models/place.dart';
import '../../models/plan.dart';
import '../../state/app_controller.dart';
import '../labels.dart';
import '../map/google_map_view.dart';
import '../map/map_points.dart';
import '../map/osm_map_view.dart';
import '../panels/add_place_sheet.dart';
import '../panels/place_detail_sheet.dart';
import '../settings/settings_screen.dart';
import '../theme.dart';
import 'plan_timeline.dart';
import 'route_success.dart';
import 'stop_row.dart';

/// Tam ekran Google haritası + altta sürüklenebilir yer listesi.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  LatLng? _focus;

  void _openPlace(String id) {
    final p = context.read<AppController>().placeById(id);
    if (p == null) return;
    setState(() => _focus = (p.lat, p.lng));
    showPlaceDetail(context, id);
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
        pins.add(MapPin(id: '__start', point: plan.start!, icon: LucideIcons.locateFixed, isStart: true));
      }
      for (final (i, s) in stops.indexed) {
        final p = c.placeById(s.placeId);
        if (p == null) continue;
        pins.add(MapPin(
            id: p.id, point: (p.lat, p.lng), icon: categoryIcon(p.category), label: '${i + 1}', done: p.visited));
        if (s.legFromPrev.polyline.length > 1) {
          lines.add(MapLine(s.legFromPrev.polyline, estimated: s.legFromPrev.estimated));
        }
      }
      final planned = {for (final s in stops) s.placeId};
      for (final p in c.places.where((p) => p.visited && !planned.contains(p.id))) {
        pins.add(MapPin(id: p.id, point: (p.lat, p.lng), icon: categoryIcon(p.category), done: true));
      }
    } else {
      for (final p in c.places) {
        pins.add(MapPin(id: p.id, point: (p.lat, p.lng), icon: categoryIcon(p.category), done: p.visited));
      }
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
                  bottomPadding: size.height * 0.38,
                  onPinTap: _openPlace,
                  onLongPress: (p) => showAddPlace(context, at: p),
                )
              : OsmMapView(
                  pins: pins,
                  lines: lines,
                  focus: _focus,
                  bottomPadding: size.height * 0.38,
                  onPinTap: _openPlace,
                  onLongPress: (p) => showAddPlace(context, at: p),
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
            )
                .animate()
                .fadeIn(delay: 150.ms, duration: 450.ms)
                .slideY(begin: -0.6, curve: Curves.easeOutCubic, duration: 550.ms),
            if (c.online == false)
              _OfflineBanner(text: c.hasApiKey ? l.noConnection : l.noConnectionNav, onRetry: c.checkOnline),
          ]),
        ),
        DraggableScrollableSheet(
          initialChildSize: 0.42,
          minChildSize: 0.2,
          maxChildSize: 0.92,
          builder: (context, scroll) => _Sheet(
            scroll: scroll,
            plan: plan,
            stops: stops,
            onAdd: () => showAddPlace(context),
            onOpen: _openPlace,
          ).animate().fadeIn(duration: 400.ms).slideY(begin: 0.3, curve: Curves.easeOutCubic, duration: 650.ms),
        ),
      ]),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({
    required this.title,
    required this.showLayer,
    required this.layer,
    required this.onLayer,
    required this.onSettings,
  });

  final String title;
  final bool showLayer;
  final MapLayer layer;
  final ValueChanged<MapLayer> onLayer;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    // Yüzen beyaz hap (başlık) + yanında yuvarlak ayarlar butonu
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(children: [
        Expanded(
          child: Material(
            color: Colors.white,
            elevation: 3,
            shadowColor: Colors.black26,
            shape: const StadiumBorder(),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 10, 6),
              child: Row(children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.asset('assets/icon/app_icon.png', width: 34, height: 34),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
                ),
                if (showLayer)
                  SegmentedButton<MapLayer>(
                    showSelectedIcon: false,
                    style: const ButtonStyle(visualDensity: VisualDensity.compact),
                    segments: [
                      ButtonSegment(value: MapLayer.normal, label: Text(l.mapNormal)),
                      ButtonSegment(value: MapLayer.satellite, label: Text(l.mapSatellite)),
                    ],
                    selected: {layer},
                    onSelectionChanged: (s) => onLayer(s.first),
                  ),
              ]),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Material(
          color: Colors.white,
          elevation: 3,
          shadowColor: Colors.black26,
          shape: const CircleBorder(),
          child: IconButton(
            key: const ValueKey('open-settings'),
            icon: const Icon(LucideIcons.settings, color: kText),
            onPressed: onSettings,
          ),
        ),
      ]),
    );
  }
}

class _OfflineBanner extends StatelessWidget {
  const _OfflineBanner({required this.text, required this.onRetry});
  final String text;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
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
  });

  final ScrollController scroll;
  final RoutePlan? plan;
  final List<PlannedStop> stops;
  final VoidCallback onAdd;
  final ValueChanged<String> onOpen;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final text = Theme.of(context).textTheme;
    final plan = this.plan;

    Widget? timeline;
    final rows = <Widget>[];
    if (stops.isNotEmpty) {
      final items = <TimelineStop>[];
      for (final (i, st) in stops.indexed) {
        final p = c.placeById(st.placeId);
        if (p == null) continue;
        final prev = i > 0 ? c.placeById(stops[i - 1].placeId) : null;
        items.add(TimelineStop(
          number: i + 1,
          category: p.category,
          title: p.name.isEmpty ? l.newPlace : p.name,
          subtitle: '${categoryLabel(l, p.category)} · ${reasonText(l, st.reason, prev?.name)}',
          legBefore: legText(l, st.legFromPrev),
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
        startLabel: plan?.start != null ? l.yourLocation : null,
      );
      // Önceki turda gidilip yeni plana girmeyen yerler çizelgenin altında.
      final planned = {for (final s in stops) s.placeId};
      for (final p in c.places.where((p) => p.visited && !planned.contains(p.id))) {
        rows.add(_swipeToDelete(
          context,
          p,
          StopRow(
            category: p.category,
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
              child: Text(l.placesSummary(c.places.length, c.places.where((p) => p.visited).length),
                  style: text.labelLarge?.copyWith(color: kGrey)),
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
                  icon: LucideIcons.route,
                  label: c.planning ? l.planning : l.planRoute,
                  primary: true,
                  busy: c.planning,
                  onTap: c.planning || c.places.isEmpty
                      ? null
                      : () async {
                          await c.planRoute();
                          if (context.mounted && c.lastError == null && c.plan != null) {
                            showRouteSuccess(context);
                          }
                        },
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
  const _ActionButton({required this.icon, required this.label, this.onTap, this.primary = false, this.busy = false});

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
