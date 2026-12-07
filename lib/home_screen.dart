import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animations/animations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'auth_screens.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  int _tab = 0;
  late AnimationController _gearCtrl;
  List<int> _grades = List<int>.of([5, 4, 4]);

  @override
  void initState() {
    super.initState();
    _gearCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 450));
  }

  @override
  void dispose() {
    _gearCtrl.dispose();
    super.dispose();
  }

  void _openSettings() {
    HapticFeedback.lightImpact();
    _gearCtrl.forward(from: 0.0);
    final colors = [
      const Color(0xFF3B5BA9),
      const Color(0xFF2D6A4F),
      const Color(0xFF9C4138),
      const Color(0xFF6B4FA8),
    ];
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Настройки Material You', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            const Text('Цветовая палитра (волна от нажатия):', style: TextStyle(fontSize: 13)),
            const SizedBox(height: 12),
            Row(
              children: [
                for (var c in colors)
                  GestureDetector(
                    onTapDown: (d) {
                      HapticFeedback.selectionClick();
                      themeCtrl.setSeed(c, d.globalPosition);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 14),
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            ListTile(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              tileColor: Theme.of(context).colorScheme.errorContainer,
              leading: Icon(Icons.logout_rounded, color: Theme.of(context).colorScheme.onErrorContainer),
              title: Text(
                'Сбросить пин-код и выйти',
                style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer, fontWeight: FontWeight.w600),
              ),
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove('user_pin');
                if (!mounted) return;
                Navigator.pop(ctx);
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = themeCtrl.mode == ThemeMode.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('SchoolYou 73', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          GestureDetector(
            onTapDown: (details) {
              HapticFeedback.lightImpact();
              themeCtrl.toggleTheme(details.globalPosition);
            },
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 500),
                transitionBuilder: (child, anim) {
                  return RotationTransition(
                    turns: Tween(begin: isDark ? 0.85 : 0.0, end: 1.0)
                        .animate(CurvedAnimation(parent: anim, curve: Curves.elasticOut)),
                    child: ScaleTransition(scale: anim, child: child),
                  );
                },
                child: Icon(
                  isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                  key: ValueKey(isDark),
                ),
              ),
            ),
          ),
          IconButton(
            onPressed: _openSettings,
            icon: RotationTransition(
              turns: Tween(begin: 0.0, end: 0.5).animate(CurvedAnimation(parent: _gearCtrl, curve: Curves.easeOutBack)),
              child: const Icon(Icons.settings_rounded),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: PageTransitionSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, anim, sec) => FadeThroughTransition(animation: anim, secondaryAnimation: sec, child: child),
        child: _tab == 0 ? _buildToday(cs) : _buildCalculator(cs),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() => _tab = i);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Сегодня'),
          NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate_rounded), label: 'Оценки'),
        ],
      ),
    );
  }

  Widget _buildToday(ColorScheme cs) {
    final lessons = [
      ('Алгебра', '09:30 – 10:15 • Каб. 304', 'Логарифмические уравнения. № 314–318 письменно.', '5'),
      ('Физика', '10:30 – 11:15 • Каб. 212', 'Параграф 18, задачи № 142–145 в рабочей тетради.', '5'),
      ('Информатика', '11:30 – 12:15 • Каб. 401', 'Написать сортировку списка на Python.', '4'),
    ];

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(28)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Сейчас идет • Осталось 14 мин', style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text('Алгебра', style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
              const SizedBox(height: 14),
              LinearProgressIndicator(value: 0.68, borderRadius: BorderRadius.circular(8)),
            ],
          ),
        ),
        const SizedBox(height: 18),
        for (int i = 0; i < lessons.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: OpenContainer(
              transitionDuration: const Duration(milliseconds: 520),
              transitionType: ContainerTransitionType.fadeThrough,
              closedColor: cs.surfaceContainerLow,
              openColor: cs.surface,
              closedElevation: 0,
              closedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
              openBuilder: (_, __) => Scaffold(
                appBar: AppBar(title: Text(lessons[i].$1)),
                body: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(lessons[i].$2, style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(24)),
                        child: Text(lessons[i].$3, style: const TextStyle(fontSize: 18, height: 1.5)),
                      ),
                    ],
                  ),
                ),
              ),
              closedBuilder: (_, open) => ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                leading: CircleAvatar(backgroundColor: cs.secondaryContainer, child: Text('${i + 2}')),
                title: Text(lessons[i].$1, style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(lessons[i].$3, maxLines: 1, overflow: TextOverflow.ellipsis),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: cs.tertiaryContainer, borderRadius: BorderRadius.circular(14)),
                  child: Text(lessons[i].$4, style: TextStyle(fontWeight: FontWeight.bold, color: cs.onTertiaryContainer)),
                ),
                onTap: () {
                  HapticFeedback.lightImpact();
                  open();
                },
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildCalculator(ColorScheme cs) {
    final avg = (_grades.reduce((a, b) => a + b) / _grades.length).toStringAsFixed(2);
    final options = List<int>.of([5, 4, 3]);
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(28)),
            child: Column(
              children: [
                Text('Средний балл • Алгебра', style: TextStyle(color: cs.onPrimaryContainer)),
                Text(avg, style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                Wrap(
                  spacing: 8,
                  children: _grades.map((g) => Chip(label: Text('$g', style: const TextStyle(fontWeight: FontWeight.bold)))).toList(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              for (var g in options)
                FilledButton(
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    setState(() => _grades.add(g));
                  },
                  child: Text('+$g'),
                ),
              OutlinedButton(
                onPressed: () => setState(() => _grades = List<int>.of([5, 4, 4])),
                child: const Text('Сброс'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
