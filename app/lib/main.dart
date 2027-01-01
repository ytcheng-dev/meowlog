import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'screens/main_screen.dart';
import 'styles/layout_css.dart';

const _appLocale = Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant', countryCode: 'TW');

void main() {
  runApp(ProviderScope(
    retry: (retryCount, error) => null,
    child: const MeowLogApp()
  ));
}

class MeowLogApp extends StatelessWidget {
  const MeowLogApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '喵誌',
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: ThemeMode.system,
      locale: _appLocale,
      supportedLocales: const [_appLocale],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate
      ],
      home: const MainScreen()
    );
  }
}
