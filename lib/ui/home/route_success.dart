import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

LottieComposition? _composition;

/// Açılışta önceden yüklenir; yüklenmemişse (ör. testler) animasyon atlanır.
Future<void> preloadRouteSuccess() async {
  try {
    _composition ??= await AssetLottie('assets/lottie/success.json').load();
  } catch (_) {
    _composition = null;
  }
}

/// Rota hesaplanınca ortada bir kez oynayan mavi ✓; bitince kendiliğinden kapanır.
Future<void> showRouteSuccess(BuildContext context) async {
  final comp = _composition;
  if (comp == null) return;
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '',
    barrierColor: Colors.black12,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (_, __, ___) => _SuccessView(composition: comp),
  );
}

class _SuccessView extends StatefulWidget {
  const _SuccessView({required this.composition});
  final LottieComposition composition;

  @override
  State<_SuccessView> createState() => _SuccessViewState();
}

class _SuccessViewState extends State<_SuccessView> with SingleTickerProviderStateMixin {
  late final _c = AnimationController(vsync: this, duration: widget.composition.duration);

  @override
  void initState() {
    super.initState();
    _c.forward().whenComplete(() {
      if (mounted) Navigator.of(context).pop();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Center(
        child: SizedBox(
          key: const ValueKey('route-success'),
          width: 200,
          height: 200,
          child: Lottie(composition: widget.composition, controller: _c),
        ),
      );
}
