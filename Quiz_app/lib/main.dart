import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ads/ad_ids.dart';
import 'screens/app_shell.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const QuizApp());
  if (AdIds.isNativePlatform) {
    // Ads are optional. Do not hold the first Flutter frame while the native
    // SDK initializes, since a failed or slow ad request must not block launch.
    MobileAds.instance.initialize().catchError((Object error) {
      debugPrint('AdMob initialization failed: $error');
    });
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
