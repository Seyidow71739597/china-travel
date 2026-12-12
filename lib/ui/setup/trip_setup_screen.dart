import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/category.dart';
import '../../models/leg.dart';
import '../../models/place.dart';
import '../../models/trip.dart';
import '../../services/airports.dart';
import '../../state/app_controller.dart';
import '../category_tile.dart';
import '../labels.dart';
import '../../services/google_client.dart';
import '../panels/add_place_sheet.dart';
import '../panels/map_pick_page.dart';
import '../panels/mini_map.dart';
import '../theme.dart';

/// Kalkış (Aşgabat, sabit), Çin'deki varış havalimanı ve ilk hedef.
/// [firstRun]: açılışta kendiliğinden açıldı; «Soňrak» bir daha sormaz.
class TripSetupScreen extends StatefulWidget {
  const TripSetupScreen({super.key, this.firstRun = false});

  final bool firstRun;

  @override
  State<TripSetupScreen> createState() => _TripSetupScreenState();
}

class _TripSetupScreenState extends State<TripSetupScreen> {
  final _query = TextEditingController();
  late TripSettings _draft = context.read<AppController>().trip;

  /// «Google-da gözle» sonuçları; null = aranmadı.
  List<PlaceCandidate>? _google;
  bool _searching = false;

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  Future<void> _searchGoogle() async {
    final q = _query.text.trim();
    if (q.isEmpty || _searching) return;
    setState(() => _searching = true);
    final r = await context.read<AppController>().searchAirportsOnline(q);
    if (mounted) {
      setState(() {
        _searching = false;
        _google = r;
      });
    }
  }

  void _pickGoogle(PlaceCandidate p) {
    _query.clear();
    FocusScope.of(context).unfocus();
    setState(() {
      _google = null;
      _draft = _draft.copyWith(arrivalName: p.name, arrivalCode: '', arrival: (p.lat, p.lng));
    });
  }

  void _pickAirport(Airport a) {
    _google = null;
    _query.clear();
    FocusScope.of(context).unfocus();
    setState(() => _draft = context.read<AppController>().tripWithAirport(_draft, a));
  }

  Future<void> _addByCoords() async {
    final c = context.read<AppController>();
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    final input = await showDialog<(String, String)>(context: context, builder: (_) => const _CoordsDialog());
    if (input == null || !mounted) return;
    var loc = await c.parseInput(input.$2);
    if (!mounted) return;
    if (loc != null && loc.systemIsGuess) {
      final sys = await askCoordSystem(context);
      if (sys == null) return;
      loc = loc.withSystem(sys);
    }
    final p = loc == null ? null : await c.placeFromParsed(loc);
    if (!mounted) return;
    if (p == null) {
      messenger.showSnackBar(SnackBar(content: Text(l.invalidLink)));
      return;
    }
    setState(() => _draft = _draft.copyWith(
          arrivalName: input.$1.isEmpty ? l.airportName : input.$1,
          arrivalCode: '',
          arrival: (p.lat, p.lng),
        ));
  }

  Future<void> _firstFromList() async {
    final c = context.read<AppController>();
    final l = AppLocalizations.of(context)!;
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
          child: c.places.isEmpty
              ? Padding(padding: const EdgeInsets.all(32), child: Text(l.noPlacesYet, textAlign: TextAlign.center))
              : ListView(shrinkWrap: true, children: [
                  for (final p in c.places)
                    ListTile(
                      key: ValueKey('pick-${p.id}'),
                      leading: CategoryTile(category: p.category, size: 40, image: c.placeIcon(p.id)),
                      title: Text(p.name.isEmpty ? l.newPlace : p.name),
                      subtitle: Text(categoryLabel(l, p.category)),
                      onTap: () => Navigator.pop(ctx, p.id),
                    ),
                ]),
        ),
      ),
    );
    if (id != null) setState(() => _draft = _draft.copyWith(firstDestinationId: id));
  }

  Future<void> _firstNew({LatLng? at}) async {
    final id = await showAddPlace(context, at: at, category: PlaceCategory.hotel);
    if (id != null && mounted) setState(() => _draft = _draft.copyWith(firstDestinationId: id));
  }

  Future<void> _firstOnMap() async {
    final at = await pickPointOnMap(context);
    if (at != null && mounted) await _firstNew(at: at);
  }

  static String _date(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

  Future<void> _pickDates() async {
    final now = DateTime.now();
    final s = _draft.startDate;
    final e = _draft.endDate;
    final r = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
      initialDateRange: s != null && e != null ? DateTimeRange(start: s, end: e) : null,
    );
    if (r != null && mounted) setState(() => _draft = _draft.copyWith(startDate: r.start, endDate: r.end));
  }

  /// Şehir: listedeki bir yerin noktası + kullanıcının yazdığı ad.
  Future<void> _addStage() async {
    final c = context.read<AppController>();
    final l = AppLocalizations.of(context)!;
    final id = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(ctx).height * 0.7),
          child: c.places.isEmpty
              ? Padding(padding: const EdgeInsets.all(32), child: Text(l.noPlacesYet, textAlign: TextAlign.center))
              : ListView(shrinkWrap: true, children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Text(l.tripStagePick, style: Theme.of(ctx).textTheme.titleMedium),
                  ),
                  for (final p in c.places)
                    ListTile(
                      key: ValueKey('stage-pick-${p.id}'),
                      leading: CategoryTile(category: p.category, size: 40, image: c.placeIcon(p.id)),
                      title: Text(p.name.isEmpty ? l.newPlace : p.name),
                      onTap: () => Navigator.pop(ctx, p.id),
                    ),
                ]),
        ),
      ),
    );
    final p = id == null ? null : c.placeById(id);
    if (p == null || !mounted) return;
    final ctl = TextEditingController();
    final name = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l.tripStageName),
        content: TextField(key: const ValueKey('stage-name'), controller: ctl, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(l.cancel)),
          FilledButton(
              key: const ValueKey('stage-name-ok'),
              onPressed: () => Navigator.pop(ctx, ctl.text.trim()),
              child: Text(l.save)),
        ],
      ),
    );
    if (name == null || name.isEmpty || !mounted) return;
    setState(() => _draft = _draft.copyWith(stages: [..._draft.stages, TripStage(name: name, point: (p.lat, p.lng))]));
  }

  void _moveStage(int i, int delta) {
    final list = [..._draft.stages];
    final x = list.removeAt(i);
    list.insert(i + delta, x);
    setState(() => _draft = _draft.copyWith(stages: list));
  }

  void _removeStage(int i) => setState(() => _draft = _draft.copyWith(stages: [..._draft.stages]..removeAt(i)));

  Future<void> _save() async {
    await context.read<AppController>().saveTrip(_draft);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _later() async {
    if (widget.firstRun) await context.read<AppController>().skipSetup();
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final text = Theme.of(context).textTheme;
    final arrival = _draft.arrival;
    final first = _draft.firstDestinationId == null ? null : c.placeById(_draft.firstDestinationId!);
    final results = _query.text.trim().isEmpty ? const <Airport>[] : searchAirports(_query.text).take(6).toList();

    Widget section(String title) => Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 8),
          child: Text(title, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        );

    return Scaffold(
      appBar: AppBar(title: Text(l.tripStart), automaticallyImplyLeading: !widget.firstRun),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        _InfoCard(icon: LucideIcons.planeTakeoff, title: l.departure, value: l.ashgabatAirport),
        section(l.arrivalQuestion),
        if (arrival != null) ...[
          _InfoCard(
            key: const ValueKey('arrival-selected'),
            icon: LucideIcons.planeLanding,
            title: _draft.arrivalCode.isEmpty ? l.airportName : _draft.arrivalCode,
            value: _draft.arrivalName,
          ),
          const SizedBox(height: 8),
          MiniMap(
            key: ValueKey('arrival-map-$arrival'),
            place: Place(id: '__airport', name: _draft.arrivalName, lat: arrival.$1, lng: arrival.$2),
            height: 120,
          ),
          const SizedBox(height: 12),
        ],
        TextField(
          key: const ValueKey('airport-search'),
          controller: _query,
          onChanged: (_) => setState(() => _google = null),
          onSubmitted: c.hasApiKey ? (_) => _searchGoogle() : null,
          decoration: InputDecoration(
            hintText: l.airportSearchHint,
            prefixIcon: const Icon(LucideIcons.search),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(kButtonRadius)),
          ),
        ),
        for (final a in results)
          ListTile(
            key: ValueKey('airport-${a.code}'),
            leading: const Icon(LucideIcons.planeLanding, color: kBlue),
            title: Text(a.name),
            subtitle: Text('${a.city} · ${a.code}'),
            onTap: () => _pickAirport(a),
          ),
        if (c.hasApiKey && _query.text.trim().isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const ValueKey('airport-google'),
              onPressed: _searching ? null : _searchGoogle,
              icon: _searching
                  ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(LucideIcons.search),
              label: Text(l.searchGoogle),
            ),
          ),
        for (final (i, p) in (_google ?? const <PlaceCandidate>[]).indexed)
          ListTile(
            key: ValueKey('gairport-$i'),
            leading: const Icon(LucideIcons.mapPin, color: kBlue),
            title: Text(p.name),
            subtitle: Text(p.address, maxLines: 1, overflow: TextOverflow.ellipsis),
            onTap: () => _pickGoogle(p),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('add-by-coords'),
            onPressed: _addByCoords,
            icon: const Icon(LucideIcons.mapPin),
            label: Text(l.addByCoords),
          ),
        ),
        section(l.firstQuestion),
        if (first != null)
          Card(
            key: const ValueKey('first-selected'),
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: CategoryTile(category: first.category, size: 40, image: c.placeIcon(first.id)),
              title: Text(first.name.isEmpty ? l.newPlace : first.name),
              subtitle: Text(categoryLabel(l, first.category)),
            ),
          ),
        Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            key: const ValueKey('first-from-list'),
            onPressed: _firstFromList,
            icon: const Icon(LucideIcons.list),
            label: Text(l.firstFromList),
          ),
          OutlinedButton.icon(
            key: const ValueKey('first-new'),
            onPressed: _firstNew,
            icon: const Icon(LucideIcons.bedDouble),
            label: Text(l.firstNewPlace),
          ),
          OutlinedButton.icon(
            key: const ValueKey('first-on-map'),
            onPressed: _firstOnMap,
            icon: const Icon(LucideIcons.mapPinned),
            label: Text(l.firstOnMap),
          ),
        ]),
        section(l.tripDates),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          OutlinedButton.icon(
            key: const ValueKey('trip-dates'),
            onPressed: _pickDates,
            icon: const Icon(LucideIcons.calendarDays),
            label: Text(_draft.startDate == null || _draft.endDate == null
                ? l.tripDatesPick
                : '${_date(_draft.startDate!)} – ${_date(_draft.endDate!)}'),
          ),
          if (_draft.startDate != null)
            TextButton(
              key: const ValueKey('trip-dates-clear'),
              onPressed: () => setState(() => _draft = _draft.copyWith(clearDates: true)),
              child: Text(l.tripDatesClear),
            ),
        ]),
        section(l.tripStages),
        Text(l.tripStagesHint, style: text.bodySmall?.copyWith(color: kGrey)),
        const SizedBox(height: 8),
        for (final (i, st) in _draft.stages.indexed)
          Card(
            key: ValueKey('stage-$i'),
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                radius: 16,
                backgroundColor: kBlue,
                child: Text('${i + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
              ),
              title: Text(st.name),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(
                  key: ValueKey('stage-up-$i'),
                  onPressed: i == 0 ? null : () => _moveStage(i, -1),
                  icon: const Icon(LucideIcons.chevronUp),
                ),
                IconButton(
                  key: ValueKey('stage-down-$i'),
                  onPressed: i == _draft.stages.length - 1 ? null : () => _moveStage(i, 1),
                  icon: const Icon(LucideIcons.chevronDown),
                ),
                IconButton(
                  key: ValueKey('stage-del-$i'),
                  tooltip: l.delete,
                  onPressed: () => _removeStage(i),
                  icon: const Icon(LucideIcons.trash2, color: kGrey),
                ),
              ]),
            ),
          ),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            key: const ValueKey('stage-add'),
            onPressed: _addStage,
            icon: const Icon(LucideIcons.plus),
            label: Text(l.tripStageAdd),
          ),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
          child: Row(children: [
            Expanded(
              child: OutlinedButton(
                key: const ValueKey('setup-later'),
                onPressed: _later,
                child: Text(l.later),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                key: const ValueKey('setup-save'),
                onPressed: arrival == null && first == null && _draft.stages.isEmpty && _draft.startDate == null ? null : _save,
                child: Text(l.save),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({super.key, required this.icon, required this.title, required this.value});

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(kCardRadius),
        border: Border.all(color: kBorder),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: const BoxDecoration(color: Color(0xFFDBEAFE), shape: BoxShape.circle),
          child: Icon(icon, color: kBlue, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: text.labelMedium?.copyWith(color: kGrey)),
            Text(value, style: text.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }
}

/// Ad + «giňlik, uzynlyk» (ya da Google Maps linki).
class _CoordsDialog extends StatefulWidget {
  const _CoordsDialog();

  @override
  State<_CoordsDialog> createState() => _CoordsDialogState();
}

class _CoordsDialogState extends State<_CoordsDialog> {
  final _name = TextEditingController();
  final _coords = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _coords.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return AlertDialog(
      title: Text(l.addByCoords),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(
          key: const ValueKey('coords-name'),
          controller: _name,
          decoration: InputDecoration(labelText: l.airportName),
        ),
        TextField(
          key: const ValueKey('coords-text'),
          controller: _coords,
          decoration: InputDecoration(labelText: l.linkHint),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
        TextButton(
          key: const ValueKey('coords-ok'),
          onPressed: () => Navigator.pop(context, (_name.text.trim(), _coords.text.trim())),
          child: Text(l.continueBtn),
        ),
      ],
    );
  }
}
