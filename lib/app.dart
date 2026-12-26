import 'package:flutter/material.dart';
import 'package:typemotion/core/theme/app_theme.dart';
import 'package:typemotion/presentation/screens/splash_screen.dart';

class TypeMotionApp extends StatelessWidget {
  const TypeMotionApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TypeMotion',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const SplashScreen(),
    );
  }
}
