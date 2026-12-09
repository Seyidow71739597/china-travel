import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

const _red = Color(0xFFDC2626);

/// Basılı tutunca soldan kırmızı dolar; dolunca ✓ ve [doneLabel] görünür, sonra [onDeleted].
/// Erken bırakılırsa dolgu geri çekilir ve hiçbir şey silinmez.
class HoldToDelete extends StatefulWidget {
  const HoldToDelete({super.key, required this.label, required this.doneLabel, required this.onDeleted});

  final String label;
  final String doneLabel;
  final VoidCallback onDeleted;

  @override
  State<HoldToDelete> createState() => _HoldToDeleteState();
}

class _HoldToDeleteState extends State<HoldToDelete> with TickerProviderStateMixin {
  late final _hold = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
  late final _done = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));

  @override
  void initState() {
    super.initState();
    _hold.addStatusListener((s) {
      if (s == AnimationStatus.completed && !_done.isAnimating && _done.value == 0) {
        HapticFeedback.mediumImpact();
        _done.forward().whenComplete(() {
          if (mounted) widget.onDeleted();
        });
      }
    });
  }

  @override
  void dispose() {
    _hold.dispose();
    _done.dispose();
    super.dispose();
  }

  bool get _finished => _done.value > 0;

  Widget _content(Color color, IconData icon, String text) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 15)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Listener(
      key: const ValueKey('hold-delete'),
      onPointerDown: (_) {
        if (!_finished) _hold.forward();
      },
      onPointerUp: (_) {
        if (!_finished) _hold.reverse();
      },
      onPointerCancel: (_) {
        if (!_finished) _hold.reverse();
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_hold, _done]),
        builder: (context, _) {
          final r = BorderRadius.circular(14);
          return Container(
            height: 52,
            decoration: BoxDecoration(
              color: _red.withValues(alpha: 0.06),
              borderRadius: r,
              border: Border.all(color: _red.withValues(alpha: 0.5), width: 1.2),
            ),
            child: ClipRRect(
              borderRadius: r,
              child: Stack(fit: StackFit.expand, children: [
                _content(_red, LucideIcons.trash2, widget.label),
                // dolgu: altındaki metni beyaz olarak açığa çıkarır
                ClipRect(
                  clipper: _FractionClipper(_hold.value),
                  child: ColoredBox(
                    color: _red,
                    child: _finished
                        ? Transform.scale(
                            scale: Curves.easeOutBack.transform(_done.value),
                            child: _content(Colors.white, LucideIcons.circleCheck, widget.doneLabel),
                          )
                        : _content(Colors.white, LucideIcons.trash2, widget.label),
                  ),
                ),
              ]),
            ),
          );
        },
      ),
    );
  }
}

class _FractionClipper extends CustomClipper<Rect> {
  const _FractionClipper(this.fraction);
  final double fraction;

  @override
  Rect getClip(Size size) => Rect.fromLTWH(0, 0, size.width * fraction, size.height);

  @override
  bool shouldReclip(_FractionClipper old) => old.fraction != fraction;
}
