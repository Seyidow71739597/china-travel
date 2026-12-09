import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:loading_animation_widget/loading_animation_widget.dart';

import '../../l10n/app_localizations.dart';
import '../theme.dart';

/// Açılış: ikon + yükleniyor noktaları; [ready] bitince uçak sağ üste uçar,
/// perde silinir ve altındaki [child] (ana ekran) görünür.
class SplashGate extends StatefulWidget {
  const SplashGate({super.key, required this.ready, required this.child});

  final Future<void> ready;
  final Widget child;

  @override
  State<SplashGate> createState() => _SplashGateState();
}

const _leaveDuration = Duration(milliseconds: 850);

class _SplashGateState extends State<SplashGate> {
  bool _ready = false;
  bool _gone = false;

  @override
  void initState() {
    super.initState();
    widget.ready.whenComplete(() async {
      if (!mounted) return;
      setState(() => _ready = true);
      // çıkış animasyonu (uçuş + solma) bitince perde kaldırılır
      await Future<void>.delayed(_leaveDuration);
      if (mounted) setState(() => _gone = true);
    });
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        if (_ready) Positioned.fill(child: widget.child),
        if (!_gone)
          Positioned.fill(
            child: _SplashView(leaving: _ready),
          ),
      ]);
}

class _SplashView extends StatelessWidget {
  const _SplashView({required this.leaving});

  final bool leaving;

  /// «be bold» tarzı: kelime büyüyerek, bulanıklıktan netleşerek zıplar.
  Widget _word(String text, Color color, int delayMs) => Text(
        text,
        style: TextStyle(color: color, fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 1.5, height: 1.1),
      )
          .animate()
          .fadeIn(delay: delayMs.ms, duration: 300.ms)
          .scale(begin: const Offset(0.4, 0.4), delay: delayMs.ms, duration: 550.ms, curve: Curves.easeOutBack)
          .blur(begin: const Offset(6, 6), end: Offset.zero, delay: delayMs.ms, duration: 400.ms)
          .animate(target: leaving ? 1 : 0)
          .fadeOut(duration: 250.ms)
          .slideY(end: -0.3, duration: 300.ms);

  /// Arka planda yavaşça süzülen ince halka.
  Widget _ring(double size, Offset drift, int ms) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: kBlue.withValues(alpha: 0.14), width: 1.4),
        ),
      )
          .animate(onPlay: (c) => c.repeat(reverse: true))
          .move(begin: Offset.zero, end: drift, duration: ms.ms, curve: Curves.easeInOut);

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final icon = Container(
      key: const ValueKey('splash-icon'),
      width: 112,
      height: 112,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [BoxShadow(color: Color(0x402563EB), blurRadius: 40, offset: Offset(0, 12))],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: Image.asset('assets/icon/app_icon.png', fit: BoxFit.cover),
      ),
    )
        // giriş: hafif büyüyerek belirir
        .animate()
        .fadeIn(duration: 400.ms)
        .scale(begin: const Offset(0.7, 0.7), curve: Curves.easeOutBack, duration: 600.ms)
        // beklerken yavaşça süzülür
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .moveY(begin: 0, end: -6, duration: 1400.ms, curve: Curves.easeInOut)
        // çıkış: sağ üste uçar
        .animate(target: leaving ? 1 : 0)
        .move(end: const Offset(220, -280), duration: 600.ms, curve: Curves.easeInCubic)
        .scaleXY(end: 0.5, duration: 600.ms)
        .fadeOut(delay: 250.ms, duration: 350.ms);

    // pembe → mavi parlayan nokta (TRAVEL'in sonunda)
    final dot = Container(
      width: 12,
      height: 12,
      margin: const EdgeInsets.only(left: 4, bottom: 6),
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: [Color(0xFFEC4899), kBlue]),
      ),
    )
        .animate()
        .fadeIn(delay: 1050.ms, duration: 300.ms)
        .scale(begin: Offset.zero, delay: 1050.ms, duration: 400.ms, curve: Curves.easeOutBack)
        .animate(onPlay: (c) => c.repeat(reverse: true))
        .scaleXY(begin: 1, end: 1.35, duration: 800.ms, curve: Curves.easeInOut);

    // Material: yazılara varsayılan stil verir (yoksa Flutter sarı çift çizgi çizer)
    final body = Material(
      color: Colors.white,
      child: Stack(children: [
        Positioned(top: 90, left: -40, child: _ring(180, const Offset(16, 22), 4200)),
        Positioned(top: 170, right: 30, child: _ring(46, const Offset(-10, 14), 3100)),
        Positioned(bottom: 140, left: 40, child: _ring(64, const Offset(12, -16), 3600)),
        Positioned(bottom: -60, right: -50, child: _ring(220, const Offset(-18, -12), 4800)),
        Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            icon,
            const SizedBox(height: 32),
            Text(l.welcome,
                    style: const TextStyle(color: kGrey, fontSize: 17, fontWeight: FontWeight.w500, letterSpacing: 0.3))
                .animate()
                .fadeIn(delay: 300.ms, duration: 400.ms)
                .slideY(begin: 0.6, delay: 300.ms, duration: 450.ms, curve: Curves.easeOutCubic)
                .animate(target: leaving ? 1 : 0)
                .fadeOut(duration: 250.ms),
            const SizedBox(height: 6),
            Row(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.end, children: [
              _word('CHINA', kNavy, 650),
              const SizedBox(width: 10),
              _word('TRAVEL', kBlue, 850),
              dot,
            ]),
            const SizedBox(height: 40),
            SizedBox(height: 36, child: LoadingAnimationWidget.horizontalRotatingDots(color: kBlue, size: 36))
                .animate()
                .fadeIn(delay: 1100.ms, duration: 400.ms)
                .animate(target: leaving ? 1 : 0)
                .fadeOut(duration: 200.ms),
          ]),
        ),
      ]),
    );

    // perde: uçak kalkınca solar, bitince kaldırılır
    return IgnorePointer(
      ignoring: leaving,
      child: body.animate(target: leaving ? 1 : 0).fadeOut(delay: 350.ms, duration: 450.ms, curve: Curves.easeOut),
    );
  }
}
