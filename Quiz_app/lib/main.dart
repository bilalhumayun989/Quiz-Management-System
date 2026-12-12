import 'dart:async';

import 'package:flutter/material.dart';

import 'ads/ad_ids.dart';
import 'screens/app_shell.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QuizApp());
  if (AdIds.isNativePlatform) {
    // Launch immediately; ad widgets await this same initialization before
    // requesting their first ad.
    unawaited(() async {
      try {
        await AdIds.initialize();
      } catch (error) {
        debugPrint('AdMob initialization failed: $error');
      }
    }());
  }
}

class QuizApp extends StatelessWidget {
  const QuizApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'ExamPrep',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: canvas,
      colorScheme: ColorScheme.fromSeed(seedColor: violet),
      appBarTheme: const AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
      ),
    ),
    home: const AppShell(),
  );
}
