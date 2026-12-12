import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';

import '../../l10n/app_localizations.dart';
import '../../models/category.dart';
import '../../models/leg.dart';
import '../../models/place.dart';
import '../../services/google_client.dart';
import '../../services/location_parser.dart';
import '../../state/app_controller.dart';
import '../theme.dart';
import 'category_picker.dart';

/// Görseldeki «Activity Type» ekranı gibi: arama, link/koordinat, ad, kategori.
/// [at] verilirse (haritada basılı tutma) nokta hazır gelir. Eklenen yerin id'sini döndürür.
Future<String?> showAddPlace(BuildContext context,
        {LatLng? at, PlaceCategory category = PlaceCategory.location}) =>
    showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      useSafeArea: true,
      builder: (_) => FractionallySizedBox(heightFactor: 0.94, child: _AddPlace(at: at, category: category)),
    );

/// «Bu koordinatlar nireden?» sorusu; kapatılırsa null.
Future<CoordSystem?> askCoordSystem(BuildContext context) {
  final l = AppLocalizations.of(context)!;
  return showDialog<CoordSystem>(
    context: context,
    builder: (ctx) => SimpleDialog(
      title: Text(l.coordSystemQuestion),
      children: [
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, CoordSystem.gcj02), child: Text(l.coordGcj)),
        SimpleDialogOption(onPressed: () => Navigator.pop(ctx, CoordSystem.wgs84), child: Text(l.coordWgs)),
      ],
    ),
  );
}

class _AddPlace extends StatefulWidget {
  const _AddPlace({this.at, required this.category});
  final LatLng? at;
  final PlaceCategory category;

  @override
  State<_AddPlace> createState() => _AddPlaceState();
}

class _AddPlaceState extends State<_AddPlace> {
  final _query = TextEditingController();
  final _link = TextEditingController();
  final _name = TextEditingController();
  final _website = TextEditingController();
  List<PlaceCandidate>? _results;
  bool _busy = false;
  Place? _picked;
  late PlaceCategory _category = widget.category;

  @override
  void initState() {
    super.initState();
    if (widget.at != null) {
      _picked = context.read<AppController>().placeFromMap(widget.at!);
    }
  }

  @override
  void dispose() {
    _query.dispose();
    _link.dispose();
    _name.dispose();
    _website.dispose();
    super.dispose();
  }

  Future<void> _search() async {
    final c = context.read<AppController>();
    setState(() => _busy = true);
    final r = await c.search(_query.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _results = r;
    });
  }

  void _pick(Place p) {
    setState(() {
      _picked = p;
      _results = null;
      if (p.name.isNotEmpty && _name.text.isEmpty) _name.text = p.name;
    });
  }

  Future<void> _applyLink() async {
    final c = context.read<AppController>();
    final l = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    var loc = await c.parseInput(_link.text);
    if (!mounted) return;
    setState(() => _busy = false);
    if (loc != null && loc.systemIsGuess) {
      final sys = await askCoordSystem(context);
      if (sys == null) return;
      loc = loc.withSystem(sys);
    }
    final place = loc == null ? null : await c.placeFromParsed(loc);
    if (!mounted) return;
    if (place == null) {
      messenger.showSnackBar(SnackBar(content: Text(l.invalidLink)));
      return;
    }
    _pick(place);
  }

  Future<void> _save() async {
    final p = _picked;
    if (p == null) return;
    final l = AppLocalizations.of(context)!;
    final name = _name.text.trim().isNotEmpty ? _name.text.trim() : (p.name.isNotEmpty ? p.name : l.newPlace);
    await context
        .read<AppController>()
        .addPlace(p.copyWith(name: name, category: _category, website: _website.text.trim()));
    if (mounted) Navigator.pop(context, p.id);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = context.watch<AppController>();
    final text = Theme.of(context).textTheme;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
        child: Row(children: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text(l.cancel)),
          Expanded(
            child: Text(l.addPlace,
                textAlign: TextAlign.center, style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          ),
          TextButton(onPressed: _picked == null ? null : _save, child: Text(l.save)),
        ]),
      ),
      if (_busy) const LinearProgressIndicator(minHeight: 2) else const SizedBox(height: 2),
      Expanded(
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextField(
            controller: _query,
            enabled: c.hasApiKey,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _search(),
            decoration: InputDecoration(
              prefixIcon: const Icon(LucideIcons.search, color: kGrey),
              hintText: l.searchHint,
              helperText: c.hasApiKey ? null : l.searchNeedsKey,
            ),
          ),
          if (_results != null && _results!.isEmpty)
            Padding(padding: const EdgeInsets.all(12), child: Text(l.notFound, style: const TextStyle(color: kGrey))),
          for (final r in _results ?? const <PlaceCandidate>[])
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(LucideIcons.mapPin),
              title: Text(r.name),
              subtitle: Text(r.address, maxLines: 1, overflow: TextOverflow.ellipsis),
              onTap: () => _pick(c.placeFromCandidate(r, _category)),
            ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('link-field'),
            controller: _link,
            onSubmitted: (_) => _applyLink(),
            decoration: InputDecoration(
              prefixIcon: const Icon(LucideIcons.link, color: kGrey),
              hintText: l.linkHint,
              suffixIcon: IconButton(
                key: const ValueKey('link-apply'),
                icon: const Icon(LucideIcons.check),
                onPressed: _applyLink,
              ),
            ),
          ),
          if (_picked != null) ...[
            const SizedBox(height: 12),
            Card(
              child: ListTile(
                leading: const Icon(LucideIcons.circleCheck, color: Color(0xFF16A34A)),
                title: Text(_picked!.address.isNotEmpty
                    ? _picked!.address
                    : (_picked!.name.isNotEmpty ? _picked!.name : l.newPlace)),
                subtitle: Text('${_picked!.lat.toStringAsFixed(5)}, ${_picked!.lng.toStringAsFixed(5)}'),
              ),
            ),
          ],
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('name-field'),
            controller: _name,
            decoration: InputDecoration(labelText: l.nameLabel),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('website-field'),
            controller: _website,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              prefixIcon: const Icon(LucideIcons.globe, color: kGrey),
              labelText: l.website,
              hintText: l.websiteHint,
            ),
          ),
          const SizedBox(height: 16),
          Text(l.category, style: text.labelLarge?.copyWith(color: kGrey)),
          const SizedBox(height: 8),
          CategoryPicker(selected: _category, onChanged: (cat) => setState(() => _category = cat)),
          const SizedBox(height: 8),
        ]),
      ),
    ]);
  }
}
