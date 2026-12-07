import 'package:flutter/material.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'login_screen.dart';

void main() {
  runApp(const SchoolYouApp());
}

class SchoolYouApp extends StatelessWidget {
  const SchoolYouApp({super.key});

  @override
  Widget build(BuildContext context) {
    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final lightScheme = lightDynamic ??
            ColorScheme.fromSeed(
              seedColor: const Color(0xFF4F60A8),
              brightness: Brightness.light,
            );
        final darkScheme = darkDynamic ??
            ColorScheme.fromSeed(
              seedColor: const Color(0xFF4F60A8),
              brightness: Brightness.dark,
            );

        return MaterialApp(
          title: 'SchoolYou 73',
          debugShowCheckedModeBanner: false,
          theme: ThemeData(useMaterial3: true, colorScheme: lightScheme),
          darkTheme: ThemeData(useMaterial3: true, colorScheme: darkScheme),
          themeMode: ThemeMode.system,
          home: const LoginScreen(),
        );
      },
    );
  }
}
