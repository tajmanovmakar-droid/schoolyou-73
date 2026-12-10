import 'dart:math';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'auth_screens.dart';
import 'pin_screen.dart';
import 'regions_data.dart';

class ThemeController extends ChangeNotifier {
  ThemeMode mode = ThemeMode.dark;
  Color seed = const Color(0xFF3B5BA9);
  Offset waveOrigin = Offset.zero;
  int waveTick = 0;

  bool liveWallpaper = true;
  bool shakeSnow = true;
  bool hapticsEnabled = true;
  bool glassBlur = true;
  bool stealthBlur = false;
  bool batterySaver = false;
  bool showNewsOnHome = true;
  bool navOnTop = false;
  double fontScale = 1.0;
  String fontFamily = 'Default';
  double targetAvg = 4.50;

  String regionCode = '73';
  String regionName = 'Ульяновская область';
  String regionUrl = 'https://cit73.ru';

  Future<void> loadSaved() async {
    final prefs = await SharedPreferences.getInstance();
    mode = (prefs.getBool('pref_dark_mode') ?? true) ? ThemeMode.dark : ThemeMode.light;
    seed = Color(prefs.getInt('pref_seed_color') ?? 0xFF3B5BA9);
    liveWallpaper = prefs.getBool('pref_live_wallpaper') ?? true;
    shakeSnow = prefs.getBool('pref_shake_snow') ?? true;
    hapticsEnabled = prefs.getBool('pref_haptics') ?? true;
    glassBlur = prefs.getBool('pref_glass_blur') ?? true;
    stealthBlur = prefs.getBool('pref_stealth_blur') ?? false;
    batterySaver = prefs.getBool('pref_battery_saver') ?? false;
    showNewsOnHome = prefs.getBool('pref_show_news') ?? true;
    navOnTop = prefs.getBool('pref_nav_top') ?? false;
    fontScale = prefs.getDouble('pref_font_scale') ?? 1.0;
    fontFamily = prefs.getString('pref_font_family') ?? 'Default';
    targetAvg = prefs.getDouble('pref_target_avg') ?? 4.50;
    regionCode = prefs.getString('pref_region_code') ?? '73';
    regionName = prefs.getString('pref_region_name') ?? 'Ульяновская область';
    regionUrl = prefs.getString('pref_region_url') ?? 'https://cit73.ru';
    notifyListeners();
  }

  Future<void> setRegion(RegionInfo r) async {
    regionCode = r.code;
    regionName = r.name;
    regionUrl = r.url;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pref_region_code', r.code);
    await prefs.setString('pref_region_name', r.name);
    await prefs.setString('pref_region_url', r.url);
  }

  Future<void> toggleTheme(Offset origin) async {
    waveOrigin = origin;
    waveTick++;
    mode = mode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('pref_dark_mode', mode == ThemeMode.dark);
  }

  Future<void> setSeed(Color c, Offset origin) async {
    waveOrigin = origin;
    waveTick++;
    seed = c;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('pref_seed_color', c.value);
  }

  Future<void> setBoolPref(String key, bool v) async {
    if (key == 'pref_live_wallpaper') liveWallpaper = v;
    if (key == 'pref_shake_snow') shakeSnow = v;
    if (key == 'pref_haptics') hapticsEnabled = v;
    if (key == 'pref_glass_blur') glassBlur = v;
    if (key == 'pref_stealth_blur') stealthBlur = v;
    if (key == 'pref_battery_saver') {
      batterySaver = v;
      if (v) {
        liveWallpaper = false;
        glassBlur = false;
      }
    }
    if (key == 'pref_show_news') showNewsOnHome = v;
    if (key == 'pref_nav_top') navOnTop = v;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, v);
  }

  Future<void> setFont(String fam, double scale) async {
    fontFamily = fam;
    fontScale = scale;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('pref_font_family', fam);
    await prefs.setDouble('pref_font_scale', scale);
  }

  Future<void> setTargetAvg(double v) async {
    targetAvg = v;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('pref_target_avg', v);
  }
}

final themeCtrl = ThemeController();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await themeCtrl.loadSaved();
  final prefs = await SharedPreferences.getInstance();
  final hasPin = prefs.getString('user_pin') != null;
  final hasDiary = (prefs.getString('diary_json') ?? '').isNotEmpty;
  runApp(YouSchoolApp(hasSession: hasPin && hasDiary));
}

class YouSchoolApp extends StatelessWidget {
  final bool hasSession;
  const YouSchoolApp({super.key, required this.hasSession});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: themeCtrl,
      builder: (context, _) {
        final fam = themeCtrl.fontFamily == 'Default' ? null : themeCtrl.fontFamily;
        return MaterialApp(
          title: 'YouSchool',
          debugShowCheckedModeBanner: false,
          themeMode: themeCtrl.mode,
          theme: ThemeData(
            useMaterial3: true,
            fontFamily: fam,
            colorScheme: ColorScheme.fromSeed(seedColor: themeCtrl.seed, brightness: Brightness.light),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            fontFamily: fam,
            colorScheme: ColorScheme.fromSeed(seedColor: themeCtrl.seed, brightness: Brightness.dark),
          ),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(themeCtrl.fontScale)),
            child: _WaveOverlay(child: child!),
          ),
          home: hasSession ? const PinScreen(isSetup: false) : const LoginScreen(),
        );
      },
    );
  }
}

class _WaveOverlay extends StatefulWidget {
  final Widget child;
  const _WaveOverlay({required this.child});
  @override
  State<_WaveOverlay> createState() => _WaveOverlayState();
}

class _WaveOverlayState extends State<_WaveOverlay> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  int _lastTick = 0;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 620));
    themeCtrl.addListener(_onTheme);
  }

  void _onTheme() {
    if (themeCtrl.waveTick != _lastTick) {
      _lastTick = themeCtrl.waveTick;
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    themeCtrl.removeListener(_onTheme);
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              if (!_ctrl.isAnimating) return const SizedBox.shrink();
              return CustomPaint(
                size: MediaQuery.of(context).size,
                painter: _RippleWavePainter(
                  progress: Curves.easeOutCubic.transform(_ctrl.value),
                  origin: themeCtrl.waveOrigin,
                  color: Theme.of(context).colorScheme.primaryContainer,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _RippleWavePainter extends CustomPainter {
  final double progress;
  final Offset origin;
  final Color color;
  _RippleWavePainter({required this.progress, required this.origin, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final maxR = sqrt(size.width * size.width + size.height * size.height);
    final center = origin == Offset.zero ? Offset(size.width / 2, size.height / 2) : origin;
    canvas.drawCircle(center, maxR * progress, Paint()..color = color.withOpacity((1.0 - progress) * 0.42));
  }

  @override
  bool shouldRepaint(_RippleWavePainter old) => old.progress != progress;
}
