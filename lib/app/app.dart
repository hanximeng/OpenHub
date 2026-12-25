import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../l10n/strings.dart';
import '../util/app_locale.dart';
import '../state/app_state.dart';
import '../theme/app_theme.dart';
import 'router.dart';

class OpenHubApp extends ConsumerWidget {
  const OpenHubApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppearanceState appearance = ref.watch(appearanceProvider);
    final GoRouter router = ref.watch(routerProvider);
    final Locale? locale = ref.watch(localeProvider);
    return MaterialApp.router(
      title: 'OpenHub',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(
        brightness: Brightness.light,
        accent: appearance.accent,
      ),
      darkTheme: AppTheme.build(
        brightness: Brightness.dark,
        accent: appearance.accent,
      ),
      themeMode: appearance.mode,
      locale: locale,
      supportedLocales: const <Locale>[Locale('zh'), Locale('en')],
      localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: router,
      builder: (BuildContext context, Widget? child) {
        AppLocale.setLanguageCode(Localizations.localeOf(context).languageCode);
        return child ?? const SizedBox.shrink();
      },
    );
  }
}
