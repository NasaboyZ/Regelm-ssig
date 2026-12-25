import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'repositories/tracking_repository.dart';
import 'theme/app_colors.dart';
import 'views/startup_view.dart';

void main() {
  runApp(
    kDebugMode
        ? const Directionality(
            textDirection: TextDirection.ltr,
            child: Banner(
              message: 'Dev',
              location: BannerLocation.topEnd,
              child: MyApp(),
            ),
          )
        : const MyApp(),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({
    super.key,
    this.trackingRepository,
    this.animateOnboarding = true,
  });

  final TrackingRepository? trackingRepository;
  final bool animateOnboarding;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Regelmässig',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Record Inter',
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE8E6E8),
          thickness: 1,
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: AppColors.muted),
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          secondary: AppColors.secondary,
          surface: AppColors.backgroundColor,
        ),
        scaffoldBackgroundColor: AppColors.backgroundColor,
      ),
      home: StartupView(
        trackingRepository: trackingRepository,
        animateOnboarding: animateOnboarding,
      ),
    );
  }
}
