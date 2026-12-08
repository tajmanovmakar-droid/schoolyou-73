import 'pin_screen.dart';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_screens.dart';
import 'home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final hasPin = prefs.getString('user_pin') != null;
  runApp(SchoolYouApp(hasPin: hasPin));
}

class ThemeController extends ChangeNotifier {
  ThemeMode mode = ThemeMode.light;
  Color seed = const Color(0xFF3B5BA9);
  Offset tapOffset = Offset.zero;

  void toggleTheme(Offset offset) {
    tapOffset = offset;
    mode = mode == ThemeMode.light ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
  }

  void setSeed(Color color, Offset offset) {
    tapOffset = offset;
    seed = color;
    notifyListeners();
  }
}

final themeCtrl = ThemeController();

class SchoolYouApp extends StatelessWidget {
  final bool hasPin;
  const SchoolYouApp({super.key, required this.hasPin});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeCtrl,
      builder: (context, _) {
        return DynamicColorBuilder(
          builder: (lightDynamic, darkDynamic) {
            final light = ColorScheme.fromSeed(seedColor: themeCtrl.seed, brightness: Brightness.light);
            final dark = ColorScheme.fromSeed(seedColor: themeCtrl.seed, brightness: Brightness.dark);

            return MaterialApp(
              title: 'SchoolYou 73',
              debugShowCheckedModeBanner: false,
              theme: ThemeData(useMaterial3: true, colorScheme: light),
              darkTheme: ThemeData(useMaterial3: true, colorScheme: dark),
              themeMode: themeCtrl.mode,
              home: CircularRevealWrapper(
                child: hasPin ? const PinScreen(isSetup: false) : const LoginScreen(),
              ),
            );
          },
        );
      },
    );
  }
}

class CircularRevealWrapper extends StatefulWidget {
  final Widget child;
  const CircularRevealWrapper({super.key, required this.child});

  @override
  State<CircularRevealWrapper> createState() => _CircularRevealWrapperState();
}

class _CircularRevealWrapperState extends State<CircularRevealWrapper> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 550))..value = 1.0;
    themeCtrl.addListener(_animate);
  }

  void _animate() {
    _ctrl.forward(from: 0.0);
  }

  @override
  void dispose() {
    themeCtrl.removeListener(_animate);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        return ClipPath(
          clipper: _CircleClipper(_ctrl.value, themeCtrl.tapOffset),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

class _CircleClipper extends CustomClipper<Path> {
  final double progress;
  final Offset center;
  _CircleClipper(this.progress, this.center);

  @override
  Path getClip(Size size) {
    if (progress >= 1.0) return Path()..addRect(Offset.zero & size);
    final maxR = sqrt(size.width * size.width + size.height * size.height);
    return Path()..addOval(Rect.fromCircle(center: center, radius: maxR * progress));
  }

  @override
  bool shouldReclip(_CircleClipper old) => old.progress != progress;
}
