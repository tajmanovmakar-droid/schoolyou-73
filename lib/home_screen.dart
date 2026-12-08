import 'dart:async';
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
  Timer? _clockTimer;
  bool _loadingDiary = true;
  String _studentName = 'Ученик';
  List<DaySchedule> _days = [];
  List<SubjectGrades> _subjectGrades = [];

  @override
  void initState() {
    super.initState();
    _gearCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _themeIconCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() {});
    });
    _loadRealData();
  }

  Future<void> _loadRealData() async {
    final payload = await SgoApi.parseSavedDiary();
    if (!mounted) return;
    setState(() {
      if (payload != null) {
        _studentName = payload.studentName;
        _days = payload.days;
        _subjectGrades = payload.subjectGrades;
        final todayIdx = DateTime.now().weekday - 1;
        if (todayIdx >= 0 && todayIdx < _days.length) _selectedDayIdx = todayIdx;
      }
      _loadingDiary = false;
    });
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _gearCtrl.dispose();
    _themeIconCtrl.dispose();
    super.dispose();
  }

  int? _parseMinutes(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  Widget _buildLiveHeroCard(ColorScheme cs, List<LessonItem> lessons) {
    final now = DateTime.now();
    final nowMin = now.hour * 60 + now.minute;
    final isToday = _selectedDayIdx == (now.weekday - 1);

    String badge = 'Расписание на день';
    String title = lessons.first.subject;
    String subtitle = lessons.first.homework;
    String rightHint = lessons.first.time;
    double? progress;

    if (isToday) {
      bool found = false;
      for (int i = 0; i < lessons.length; i++) {
        final s = _parseMinutes(lessons[i].startTime);
        final e = _parseMinutes(lessons[i].endTime);
        if (s != null && e != null) {
          if (nowMin >= s && nowMin < e) {
            final left = e - nowMin;
            final total = (e - s).clamp(1, 120);
            progress = ((nowMin - s) / total).clamp(0.0, 1.0);
            badge = left <= 5 ? 'Скоро перемена! • Каб. ${lessons[i].room}' : 'Сейчас идёт • Каб. ${lessons[i].room}';
            title = lessons[i].subject;
            subtitle = lessons[i].homework;
            rightHint = 'Осталось $left мин';
            found = true;
            break;
          } else if (nowMin < s) {
            final wait = s - nowMin;
            badge = i == 0 ? 'До начала уроков' : 'Перемена • Следующий урок';
            title = lessons[i].subject;
            subtitle = lessons[i].room.isNotEmpty ? 'Кабинет ${lessons[i].room} • ${lessons[i].time}' : lessons[i].time;
            rightHint = 'Через $wait мин';
            found = true;
            break;
          }
        }
      }
      if (!found) {
        badge = 'Уроки на сегодня закончились 🎉';
        title = 'Можно отдыхать';
        subtitle = 'Всего уроков сегодня: ${lessons.length}';
        rightHint = '';
      }
    }

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(28)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(badge, style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w700, fontSize: 13)),
              ),
              if (rightHint.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(12)),
                  child: Text(rightHint, style: TextStyle(color: cs.onPrimary, fontWeight: FontWeight.bold, fontSize: 12)),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(title, style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
          const SizedBox(height: 6),
          Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onPrimaryContainer.withOpacity(0.85))),
          if (progress != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: progress, minHeight: 7),
            ),
          ],
        ],
      ),
    );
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
              child: _tab == 0 ? _buildToday(cs) : _buildSubjectsGrades(cs),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() => _tab = i);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Дневник'),
          NavigationDestination(icon: Icon(Icons.grade_outlined), selectedIcon: Icon(Icons.grade_rounded), label: 'Оценки'),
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
          _buildLiveHeroCard(cs, lessons),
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

  void _openWhatIfSheet(SubjectGrades item) {
    HapticFeedback.lightImpact();
    List<int> tempMarks = List<int>.of(item.marks);
    final options = List<int>.of([5, 4, 3]);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final cs = Theme.of(ctx).colorScheme;
          final avg = tempMarks.isEmpty ? '—' : (tempMarks.reduce((a, b) => a + b) / tempMarks.length).toStringAsFixed(2);
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item.subject, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text('Средний балл за триместр: $avg', style: TextStyle(fontSize: 16, color: cs.primary, fontWeight: FontWeight.w700)),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  alignment: WrapAlignment.center,
                  children: tempMarks.isEmpty
                      ? [const Text('Оценок пока нет')]
                      : tempMarks.map((m) => Chip(label: Text('$m', style: const TextStyle(fontWeight: FontWeight.bold)))).toList(),
                ),
                const SizedBox(height: 20),
                const Text('Добавить виртуальную оценку:', style: TextStyle(fontSize: 13)),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var g in options)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        child: FilledButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setModalState(() => tempMarks.add(g));
                          },
                          child: Text('+$g'),
                        ),
                      ),
                    OutlinedButton(
                      onPressed: () => setModalState(() => tempMarks = List<int>.of(item.marks)),
                      child: const Text('Сброс'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSubjectsGrades(ColorScheme cs) {
    if (_subjectGrades.isEmpty) {
      return const Center(child: Text('Оценки по предметам пока не загружены'));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(18),
      itemCount: _subjectGrades.length,
      itemBuilder: (_, idx) {
        final item = _subjectGrades[idx];
        final hasMarks = item.marks.isNotEmpty;
        final avgStr = hasMarks ? item.average.toStringAsFixed(2) : '—';
        final badgeBg = !hasMarks
            ? cs.surfaceContainerHighest
            : (item.average >= 4.5
                ? cs.primaryContainer
                : (item.average >= 3.5 ? cs.secondaryContainer : cs.errorContainer));

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            onTap: () => _openWhatIfSheet(item),
            borderRadius: BorderRadius.circular(22),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(22)),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.subject, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 4),
                        Text(
                          hasMarks ? 'Оценки: ${item.marks.join(", ")}' : 'Оценок за период нет',
                          style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(color: badgeBg, borderRadius: BorderRadius.circular(16)),
                    child: Text(avgStr, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
