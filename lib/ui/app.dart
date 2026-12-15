import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import '../l10n/app_localizations.dart';
import '../state/app_controller.dart';
import 'main_shell.dart';
import 'scroll_behavior.dart';
import 'splash/splash_gate.dart';
import 'theme.dart';

class TravelApp extends StatelessWidget {
  const TravelApp({super.key, this.ready});

  /// Verilirse önce açılış ekranı gösterilir, bitince ana ekran (testlerde null).
  final Future<void>? ready;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<AppController>();
    return MaterialApp(
      onGenerateTitle: (ctx) => AppLocalizations.of(ctx)!.appTitle,
      debugShowCheckedModeBanner: false,
      scrollBehavior: const AppScrollBehavior(),
      locale: Locale(c.localeCode),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: appLocalizationsDelegates,
      theme: buildTheme(),
      home: ready == null
          ? const MainShell()
          : SplashGate(ready: ready!, child: const MainShell(promptSetup: true)),
    );
  }
}

/// Uygulamanın çevirileri (testler de kullanır).
const appLocalizationsDelegates = <LocalizationsDelegate<dynamic>>[
  AppLocalizations.delegate,
  _FallbackMaterialDelegate(),
  _FallbackCupertinoDelegate(),
  _FallbackWidgetsDelegate(),
];

// Flutter'ın Material/Cupertino çevirilerinde Türkmence yok: tk için Rusça kullanılır.
Locale _base(Locale l) => l.languageCode == 'tk' ? const Locale('ru') : l;

class _FallbackMaterialDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const _FallbackMaterialDelegate();
  @override
  bool isSupported(Locale locale) => GlobalMaterialLocalizations.delegate.isSupported(_base(locale));
  @override
  Future<MaterialLocalizations> load(Locale locale) => GlobalMaterialLocalizations.delegate.load(_base(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<MaterialLocalizations> old) => false;
}

class _FallbackCupertinoDelegate extends LocalizationsDelegate<CupertinoLocalizations> {
  const _FallbackCupertinoDelegate();
  @override
  bool isSupported(Locale locale) => GlobalCupertinoLocalizations.delegate.isSupported(_base(locale));
  @override
  Future<CupertinoLocalizations> load(Locale locale) => GlobalCupertinoLocalizations.delegate.load(_base(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<CupertinoLocalizations> old) => false;
}

class _FallbackWidgetsDelegate extends LocalizationsDelegate<WidgetsLocalizations> {
  const _FallbackWidgetsDelegate();
  @override
  bool isSupported(Locale locale) => GlobalWidgetsLocalizations.delegate.isSupported(_base(locale));
  @override
  Future<WidgetsLocalizations> load(Locale locale) => GlobalWidgetsLocalizations.delegate.load(_base(locale));
  @override
  bool shouldReload(covariant LocalizationsDelegate<WidgetsLocalizations> old) => false;
}
