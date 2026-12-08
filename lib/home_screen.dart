import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animations/animations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'auth_screens.dart';
import 'sgo_api.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _tab = 0;
  int _selectedDayIdx = 0;
  late AnimationController _gearCtrl;
  late AnimationController _themeIconCtrl;
  bool _loadingDiary = true;
  String _studentName = 'Ученик';
  List<DaySchedule> _days = [];
  List<int> _grades = List<int>.of([5, 4, 4]);

  @override
  void initState() {
    super.initState();
    _gearCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _themeIconCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _loadRealData();
  }

  Future<void> _loadRealData() async {
    final payload = await SgoApi.parseSavedDiary();
    if (!mounted) return;
    setState(() {
      if (payload != null) {
        _studentName = payload.studentName;
        _days = payload.days;
        _grades = List<int>.of(payload.allMarks);
        final todayIdx = DateTime.now().weekday - 1;
        if (todayIdx >= 0 && todayIdx < _days.length) _selectedDayIdx = todayIdx;
      }
      _loadingDiary = false;
    });
  }

  @override
  void dispose() {
    _gearCtrl.dispose();
    _themeIconCtrl.dispose();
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
            Text('Профиль: $_studentName', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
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
                'Выйти из аккаунта',
                style: TextStyle(color: Theme.of(context).colorScheme.onErrorContainer, fontWeight: FontWeight.w600),
              ),
              onTap: () async {
                final prefs = await SharedPreferences.getInstance();
                await prefs.remove('user_pin');
                await prefs.remove('diary_json');
                SgoApi.rawDiaryJson = '';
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('YouSchool', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            Text(_studentName, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ],
        ),
        actions: [
          GestureDetector(
            onTapDown: (details) {
              HapticFeedback.lightImpact();
              _themeIconCtrl.forward(from: 0.0);
              themeCtrl.toggleTheme(details.globalPosition);
            },
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: AnimatedBuilder(
                animation: _themeIconCtrl,
                builder: (_, __) {
                  final t = _themeIconCtrl.value;
                  if (isDark) {
                    final jump = -10.0 * (4 * t * (1 - t));
                    return Transform.translate(
                      offset: Offset(0, jump),
                      child: Transform.rotate(
                        angle: 0.35 * (4 * t * (1 - t)),
                        child: const Icon(Icons.dark_mode_rounded),
                      ),
                    );
                  } else {
                    final curve = Curves.easeOutBack.transform(t.clamp(0.0, 1.0));
                    return Transform.rotate(
                      angle: curve * 6.28318,
                      child: const Icon(Icons.light_mode_rounded),
                    );
                  }
                },
              ),
            ),
          ),
          IconButton(
            onPressed: _openSettings,
            icon: RotationTransition(
              turns: Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _gearCtrl, curve: Curves.easeOutBack)),
              child: const Icon(Icons.settings_rounded),
            ),
          ),
        ],
      ),
      body: _loadingDiary
          ? const Center(child: CircularProgressIndicator())
          : PageTransitionSwitcher(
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
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Дневник'),
          NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate_rounded), label: 'Оценки'),
        ],
      ),
    );
  }

  Widget _buildToday(ColorScheme cs) {
    if (_days.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Сессия не загрузилась. Нажми кнопку ниже, чтобы заново войти через Госуслуги:', textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
                child: const Text('Войти заново'),
              ),
            ],
          ),
        ),
      );
    }

    final currentDay = _days[_selectedDayIdx.clamp(0, _days.length - 1)];
    final lessons = currentDay.lessons;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, idx) {
              final sel = idx == _selectedDayIdx;
              return ChoiceChip(
                label: Text(_days[idx].label, style: TextStyle(fontWeight: sel ? FontWeight.bold : FontWeight.normal)),
                selected: sel,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() => _selectedDayIdx = idx);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        if (lessons.isEmpty)
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(28)),
            child: const Center(child: Text('В этот день уроков нет', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500))),
          )
        else ...[
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(28)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Первый урок • ${lessons.first.time} ${lessons.first.room.isNotEmpty ? "• Каб. ${lessons.first.room}" : ""}',
                    style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w600)),
                const SizedBox(height: 6),
                Text(lessons.first.subject, style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                const SizedBox(height: 8),
                Text(lessons.first.homework, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onPrimaryContainer)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          for (int i = 0; i < lessons.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: OpenContainer(
                transitionDuration: const Duration(milliseconds: 580),
                transitionType: ContainerTransitionType.fadeThrough,
                closedColor: cs.surfaceContainerLow,
                openColor: cs.surface,
                closedElevation: 0,
                closedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                openBuilder: (_, __) => Scaffold(
                  appBar: AppBar(title: Text(lessons[i].subject)),
                  body: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${lessons[i].time} • Каб. ${lessons[i].room}',
                            style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600)),
                        const SizedBox(height: 16),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(24)),
                          child: Text(lessons[i].homework, style: const TextStyle(fontSize: 18, height: 1.5)),
                        ),
                      ],
                    ),
                  ),
                ),
                closedBuilder: (_, open) => ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                  leading: CircleAvatar(backgroundColor: cs.secondaryContainer, child: Text('${lessons[i].num}')),
                  title: Text(lessons[i].subject, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(lessons[i].homework, maxLines: 1, overflow: TextOverflow.ellipsis),
                  trailing: lessons[i].mark.isNotEmpty
                      ? Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(color: cs.tertiaryContainer, borderRadius: BorderRadius.circular(14)),
                          child: Text(lessons[i].mark, style: TextStyle(fontWeight: FontWeight.bold, color: cs.onTertiaryContainer)),
                        )
                      : const Icon(Icons.chevron_right_rounded),
                  onTap: () {
                    HapticFeedback.lightImpact();
                    open();
                  },
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildCalculator(ColorScheme cs) {
    final avg = _grades.isEmpty ? '0.00' : (_grades.reduce((a, b) => a + b) / _grades.length).toStringAsFixed(2);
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
                Text('Средний балл за неделю', style: TextStyle(color: cs.onPrimaryContainer)),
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
                onPressed: _loadRealData,
                child: const Text('Сброс'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
