import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'data/repositories/coloring_repository.dart';
import 'data/services/ads_service.dart';
import 'ui/core/app_theme.dart';
import 'ui/features/splash/splash_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.bgDarkBottom,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );
  runApp(MidnightHeroesColoringApp(repository: ColoringRepository()));
  unawaited(AdsService.instance.initialize());
}

class MidnightHeroesColoringApp extends StatelessWidget {
  const MidnightHeroesColoringApp({super.key, required this.repository});

  final ColoringRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Midnight Heroes Coloring Book',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.buildTheme(),
      home: SplashScreen(repository: repository),
    );
  }
}
