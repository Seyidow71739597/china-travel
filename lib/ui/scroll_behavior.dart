import 'package:flutter/material.dart';

/// Bütün programmada dik sanawlarda tutup süýşürilýän zolak (telefonda hem):
/// uzyn sanawda barmak bilen zolagy çekip gönüden-göni aşak inmek bolýar.
class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Widget buildScrollbar(BuildContext context, Widget child, ScrollableDetails details) {
    if (axisDirectionToAxis(details.direction) != Axis.vertical) return child;
    return Scrollbar(
      controller: details.controller,
      interactive: true,
      thickness: 8,
      radius: const Radius.circular(8),
      child: child,
    );
  }
}
