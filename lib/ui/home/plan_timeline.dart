import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../models/category.dart';
import '../category_tile.dart';
import '../theme.dart';

/// Çizelgedeki bir durak. [legBefore]: önceki noktadan buraya yol («4,1 km · 12 min»).
class TimelineStop {
  final int number;
  final PlaceCategory category;
  final Uint8List? image;
  final String title;
  final String subtitle;
  final String? legBefore;

  /// Önceki noktadan buraya uçuş (çizgide uçak simgesi).
  final bool flight;
  final VoidCallback onTap;
  final VoidCallback onGo;

  /// Gidildi mi; işaretliyse soluk, üstü çizili ve «Git» gizli.
  final bool visited;
  final VoidCallback onToggleVisited;
  final String id;

  /// Satırı saran isteğe bağlı bileşen (ör. kaydırarak silme).
  final Widget Function(Widget child)? wrap;

  /// Bu duraktan önce gösterilecek şehir başlığı («2 · Pekin · 18.12–19.12»); yoksa null.
  final String? section;
  const TimelineStop({
    required this.number,
    required this.category,
    this.image,
    required this.title,
    required this.subtitle,
    required this.legBefore,
    this.flight = false,
    required this.onTap,
    required this.onGo,
    required this.id,
    required this.onToggleVisited,
    this.visited = false,
    this.wrap,
    this.section,
  });
}

/// Planın dikey çizelgesi: (Siziň ýeriňiz) → 1 → 2 → …; aralarda çizgi ve yol bilgisi.
class PlanTimeline extends StatelessWidget {
  const PlanTimeline(
      {super.key, required this.stops, required this.goLabel, required this.visitedLabel, this.startLabel});

  final String visitedLabel;

  final String? startLabel;
  final List<TimelineStop> stops;
  final String goLabel;

  static const _rail = 44.0;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final children = <Widget>[];

    if (startLabel != null) {
      children.add(_node(
        circle: const _Circle(color: kBlue, child: Icon(LucideIcons.locateFixed, size: 18, color: Colors.white)),
        body: Text(startLabel!, style: text.titleSmall?.copyWith(color: kBlue)),
      ));
    }
    for (var i = 0; i < stops.length; i++) {
      final s = stops[i];
      if (s.section != null) {
        children.add(Padding(
          key: ValueKey('stage-head-$i'),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 2),
          child: Row(children: [
            const Icon(LucideIcons.building2, size: 18, color: kBlue),
            const SizedBox(width: 8),
            Expanded(
              child: Text(s.section!, style: text.titleSmall?.copyWith(color: kBlue, fontWeight: FontWeight.w700)),
            ),
          ]),
        ));
      }
      if (i > 0 || startLabel != null) children.add(_connector(text, s.legBefore, flight: s.flight));
      final row = InkWell(
        onTap: s.onTap,
        child: _node(
          circle: _Circle(
            color: s.visited ? kGrey : kNavy,
            child: Text('${s.number}',
                style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w700)),
          ),
          body: Row(children: [
            CategoryTile(category: s.category, size: 38, muted: s.visited, image: s.image),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(
                    child: Text(s.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.titleMedium?.copyWith(
                            color: s.visited ? kGrey : kText,
                            fontWeight: FontWeight.w600,
                            decoration: s.visited ? TextDecoration.lineThrough : null)),
                  ),
                ]),
                const SizedBox(height: 2),
                Text(s.subtitle, style: text.bodySmall?.copyWith(color: kGrey)),
              ]),
            ),
            if (!s.visited) TextButton(onPressed: s.onGo, child: Text(goLabel)),
            IconButton(
              key: ValueKey('visited-${s.id}'),
              tooltip: visitedLabel,
              onPressed: s.onToggleVisited,
              icon: Icon(s.visited ? LucideIcons.circleCheck : LucideIcons.circle,
                  color: s.visited ? const Color(0xFF16A34A) : kGrey),
            ),
          ]),
        ),
      );
      children.add(s.wrap?.call(row) ?? row);
    }
    // duraklar sırayla, hafif sağdan kayarak belirir
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children
          .animate(interval: 45.ms)
          .fadeIn(duration: 300.ms)
          .slideX(begin: 0.08, curve: Curves.easeOutCubic, duration: 350.ms),
    );
  }

  Widget _node({required Widget circle, required Widget body}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        child: Row(children: [
          SizedBox(width: _rail, child: Center(child: circle)),
          const SizedBox(width: 10),
          Expanded(child: body),
        ]),
      );

  /// İki nokta arasındaki dikey çizgi; yanında yol bilgisi.
  Widget _connector(TextTheme text, String? leg, {bool flight = false}) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: SizedBox(
          height: 40,
          child: Row(children: [
            SizedBox(
              width: _rail,
              child: Center(child: Container(width: 2, color: kBorder)),
            ),
            const SizedBox(width: 10),
            if (leg != null) ...[
              Icon(flight ? LucideIcons.plane : LucideIcons.arrowDown, size: 14, color: flight ? kBlue : kGrey),
              const SizedBox(width: 4),
              Expanded(
                child: Text(leg,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: text.labelMedium?.copyWith(color: kGrey)),
              ),
            ],
          ]),
        ),
      );
}

class _Circle extends StatelessWidget {
  const _Circle({required this.color, required this.child});
  final Color color;
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: child,
      );
}
