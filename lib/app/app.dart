import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants.dart';
import '../features/lan_test/lan_test_screen.dart';
import '../features/profile/profile_screen.dart';
import 'colors.dart';
import 'providers.dart';

class LanixApp extends ConsumerWidget {
  const LanixApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: kAppName,
      debugShowCheckedModeBanner: false,
      theme: _theme(),
      home: ref.watch(currentProfileProvider).when(
            data: (profile) =>
                profile == null ? const ProfileScreen() : const LanTestScreen(),
            loading: () => const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Scaffold(
              body: Center(child: Text('Ошибка базы: $e')),
            ),
          ),
    );
  }

  ThemeData _theme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: LanixColors.accent,
        secondary: LanixColors.accentBlue,
        surface: LanixColors.card,
        error: LanixColors.error,
      ),
      scaffoldBackgroundColor: LanixColors.background,
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: LanixColors.card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }
}
