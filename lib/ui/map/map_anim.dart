import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Harita animasyonlarının süreleri (ölçülü; sürekli animasyon yok).
const kIntroDuration = Duration(milliseconds: 1400);
const kRouteDrawDuration = Duration(milliseconds: 900);
const kLabelFade = Duration(milliseconds: 220);
const kPulseDuration = Duration(milliseconds: 900);
const kPulseCount = 3;

/// Google haritasında çizgiler her karede değil, bu kadar adımda güncellenir (orta seviye telefonlar için).
const kAnimSteps = 24;

int animStep(double t) => (t.clamp(0.0, 1.0) * kAnimSteps).floor();

/// Çizginin baştan [t] (0..1) kadarı; çizim animasyonu için. Arada en az 2 nokta.
List<T> partialPath<T>(List<T> pts, double t) {
  if (t <= 0 || pts.isEmpty) return const [];
  if (t >= 1) return pts;
  return pts.sublist(0, math.min(pts.length, math.max(2, (pts.length * t).ceil())));
}

/// Web Mercator: [lat] enleminde, [zoom] yakınlığında bir mantıksal pikselin metre karşılığı.
double metersPerPixel(double lat, double zoom) => 156543.03392 * math.cos(lat * math.pi / 180) / math.pow(2, zoom);

/// Telefonda «animasyonları azalt» açık mı (açıksa animasyonlar atlanır).
bool reduceMotionOf(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Çin sınırının çizilme animasyonu uygulama açıkken yalnızca bir kez oynar.
bool outlineIntroPlayed = false;

/// İlk görünüşte [duration] boyunca belirir (zamanlayıcısız; yalnız ticker). Süre sıfırsa doğrudan çizer.
class FadeInOnce extends StatefulWidget {
  const FadeInOnce({super.key, required this.child, this.duration = kLabelFade});
  final Widget child;
  final Duration duration;

  @override
  State<FadeInOnce> createState() => _FadeInOnceState();
}

class _FadeInOnceState extends State<FadeInOnce> with SingleTickerProviderStateMixin {
  late final _c =
      AnimationController(vsync: this, duration: widget.duration, value: widget.duration == Duration.zero ? 1 : 0)
        ..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(opacity: _c, child: widget.child);
}
