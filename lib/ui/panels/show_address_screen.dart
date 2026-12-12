import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../l10n/app_localizations.dart';
import '../../models/place.dart';
import '../theme.dart';

String _first(List<String> xs) => xs.firstWhere((x) => x.trim().isNotEmpty, orElse: () => '');

/// Şoföre gösterilecek/kopyalanacak adres: Çince → İngilizce → genel.
String addressToCopy(Place p) => _first([p.addressZh, p.addressEn, p.address]);

String coordsText(Place p) => '${p.lat.toStringAsFixed(5)}, ${p.lng.toStringAsFixed(5)}';

Future<void> showAddress(BuildContext context, Place p) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ShowAddressScreen(place: p)));

/// Taksi şoförüne uzatılan tam ekran adres kartı.
class ShowAddressScreen extends StatelessWidget {
  const ShowAddressScreen({super.key, required this.place});

  final Place place;

  Future<void> _copy(BuildContext context, String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context)!.copied)));
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final p = place;
    final bigName = _first([p.nameZh, p.nameEn, p.name]);
    final bigAddress = addressToCopy(p);
    // Büyük satırlar Çince ise İngilizcesi altta küçük gösterilir.
    final smallName = p.nameZh.trim().isNotEmpty ? p.nameEn.trim() : '';
    final smallAddress = p.addressZh.trim().isNotEmpty ? p.addressEn.trim() : '';
    final text = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(backgroundColor: Colors.white, title: Text(l.showAddress)),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.all(24), children: [
          Text(bigName,
              textAlign: TextAlign.center, style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700)),
          if (bigAddress.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(bigAddress, textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, height: 1.3)),
          ],
          if (smallName.isNotEmpty || smallAddress.isNotEmpty) const SizedBox(height: 24),
          if (smallName.isNotEmpty)
            Text(smallName, textAlign: TextAlign.center, style: text.titleMedium),
          if (smallAddress.isNotEmpty)
            Text(smallAddress, textAlign: TextAlign.center, style: text.bodyLarge?.copyWith(color: kGrey)),
          const SizedBox(height: 16),
          Text(coordsText(p), textAlign: TextAlign.center, style: text.bodyMedium?.copyWith(color: kGrey)),
          const SizedBox(height: 32),
          if (bigAddress.isNotEmpty)
            FilledButton.icon(
              key: const ValueKey('copy-address'),
              onPressed: () => _copy(context, bigAddress),
              icon: const Icon(LucideIcons.copy),
              label: Text(l.copyAddress),
            ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const ValueKey('copy-coords'),
            onPressed: () => _copy(context, coordsText(p)),
            icon: const Icon(LucideIcons.mapPin),
            label: Text(l.copyCoords),
          ),
        ]),
      ),
    );
  }
}
