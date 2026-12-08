import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animations/animations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'auth_screens.dart';
import 'sgo_api.dart';
import 'morph_timer.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _tab = 0;
  int _selectedDayIdx = 0;
  int _todayDayIdx = 0;
  final ScrollController _daysScrollCtrl = ScrollController();
  late AnimationController _gearCtrl;
  late AnimationController _themeIconCtrl;
  Timer? _clockTimer;
  bool _loadingDiary = true;
  bool _godMode = false;
  int _demoMorphSeconds = 0;
  String _studentName = 'Ученик';
  List<DaySchedule> _days = [];
  List<SubjectGrades> _subjectGrades = [];
  Set<String> _doneHw = {};
  Map<String, String> _notes = {};

  @override
  void initState() {
    super.initState();
    _gearCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _themeIconCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_demoMorphSeconds > 0) _demoMorphSeconds--;
      });
    });
    _loadRealData();
  }

  Future<void> _loadRealData() async {
    final prefs = await SharedPreferences.getInstance();
    final doneList = prefs.getStringList('done_hw') ?? [];
    final notesRaw = prefs.getString('lesson_notes') ?? '{}';
    final payload = await SgoApi.parseSavedDiary();
    if (!mounted) return;
    setState(() {
      _doneHw = doneList.toSet();
      _notes = Map<String, String>.from(json.decode(notesRaw));
      if (payload != null) {
        _studentName = payload.studentName;
        _days = payload.days;
        _subjectGrades = payload.subjectGrades;
        _todayDayIdx = payload.todayIndex;
        _selectedDayIdx = payload.todayIndex;
      }
      _loadingDiary = false;
    });
    _jumpToDay(_selectedDayIdx);
  }

  void _jumpToDay(int index) {
    setState(() => _selectedDayIdx = index);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_daysScrollCtrl.hasClients) {
        final offset = (index * 112.0 - 80.0).clamp(0.0, _daysScrollCtrl.position.maxScrollExtent);
        _daysScrollCtrl.animateTo(offset, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
      }
    });
  }

  Future<void> _toggleDone(String uid) async {
    HapticFeedback.selectionClick();
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_doneHw.contains(uid)) {
        _doneHw.remove(uid);
      } else {
        _doneHw.add(uid);
      }
    });
    await prefs.setStringList('done_hw', _doneHw.toList());
  }

  Future<void> _saveNote(String uid, String text) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (text.trim().isEmpty) {
        _notes.remove(uid);
      } else {
        _notes[uid] = text.trim();
      }
    });
    await prefs.setString('lesson_notes', json.encode(_notes));
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _daysScrollCtrl.dispose();
    _gearCtrl.dispose();
    _themeIconCtrl.dispose();
    super.dispose();
  }

  int? _parseSeconds(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return h * 3600 + m * 60;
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
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Профиль: $_studentName', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              const Text('Цветовая палитра (волна от нажатия):', style: TextStyle(fontSize: 13)),
              const SizedBox(height: 10),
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
              const SizedBox(height: 16),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Режим отличника (5.00)', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Превращает все оценки на экране в пятёрки'),
                value: _godMode,
                onChanged: (v) {
                  HapticFeedback.mediumImpact();
                  setState(() => _godMode = v);
                  setModalState(() {});
                },
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
                onPressed: () {
                  HapticFeedback.mediumImpact();
                  Navigator.pop(ctx);
                  setState(() {
                    _tab = 0;
                    _demoMorphSeconds = 15;
                  });
                },
                icon: const Icon(Icons.timer_rounded),
                label: const Text('Тест морфинга фигур (15 сек)'),
              ),
              const SizedBox(height: 12),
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
            const Text('YouSchool 2.0', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
            Text(_studentName, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ],
        ),
        actions: [
          if (_tab == 0 && _selectedDayIdx != _todayDayIdx && _days.isNotEmpty)
            TextButton(
              onPressed: () {
                HapticFeedback.selectionClick();
                _jumpToDay(_todayDayIdx);
              },
              child: const Text('Сегодня'),
            ),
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

  Widget _buildLiveHeroCard(ColorScheme cs, List<LessonItem> lessons) {
    final now = DateTime.now();
    final nowSec = now.hour * 3600 + now.minute * 60 + now.second;
    final isToday = _selectedDayIdx == _todayDayIdx;

    String badge = 'Расписание на выбранный день';
    String title = lessons.first.subject;
    String subtitle = lessons.first.homework;
    String rightHint = lessons.first.time;
    int? secondsLeft = _demoMorphSeconds > 0 ? _demoMorphSeconds : null;
    double? progress;
    bool showTomorrowBtn = false;

    if (_demoMorphSeconds > 0) {
      badge = 'ТЕСТ МОРФИНГА ФИГУР';
      title = 'До звонка остались секунды!';
      subtitle = 'Каждую секунду фигура перетекает в новую форму Material 3';
    } else if (isToday) {
      bool found = false;
      for (int i = 0; i < lessons.length; i++) {
        final s = _parseSeconds(lessons[i].startTime);
        final e = _parseSeconds(lessons[i].endTime);
        if (s != null && e != null) {
          if (nowSec >= s && nowSec < e) {
            final leftSec = e - nowSec;
            final leftMin = (leftSec / 60).ceil();
            final total = (e - s).clamp(1, 7200);
            progress = ((nowSec - s) / total).clamp(0.0, 1.0);
            badge = leftSec <= 60
                ? 'ФИНИШНАЯ ПРЯМАЯ! • Каб. ${lessons[i].room}'
                : (leftMin <= 5 ? 'Скоро перемена! • Каб. ${lessons[i].room}' : 'Сейчас идёт • Каб. ${lessons[i].room}');
            title = lessons[i].subject;
            subtitle = lessons[i].homework;
            if (leftSec < 60) {
              secondsLeft = leftSec;
              rightHint = '';
            } else {
              rightHint = 'Осталось $leftMin мин';
            }
            found = true;
            break;
          } else if (nowSec < s) {
            final waitSec = s - nowSec;
            final waitMin = (waitSec / 60).ceil();
            badge = waitSec <= 60
                ? 'ЗВОНОК ЧЕРЕЗ СЕКУНДЫ!'
                : (i == 0 ? 'До начала уроков' : 'Перемена • Следующий урок');
            title = lessons[i].subject;
            subtitle = lessons[i].room.isNotEmpty ? 'Кабинет ${lessons[i].room} • ${lessons[i].time}' : lessons[i].time;
            if (waitSec < 60) {
              secondsLeft = waitSec;
              rightHint = '';
            } else {
              rightHint = 'Через $waitMin мин';
            }
            found = true;
            break;
          }
        }
      }
      if (!found) {
        badge = 'Уроки на сегодня закончились';
        title = 'Можно отдыхать';
        subtitle = 'Всего уроков сегодня: ${lessons.length}';
        rightHint = '';
        showTomorrowBtn = _selectedDayIdx + 1 < _days.length;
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
              if (secondsLeft != null)
                ExpressiveMorphTimer(seconds: secondsLeft, cs: cs)
              else if (rightHint.isNotEmpty)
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
          Text(
            subtitle.contains('http') ? 'Прикреплено интерактивное задание (ЦОК)' : subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: cs.onPrimaryContainer.withOpacity(0.85)),
          ),
          if (progress != null) ...[
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(value: progress, minHeight: 7),
            ),
          ],
          if (showTomorrowBtn) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () {
                HapticFeedback.selectionClick();
                _jumpToDay(_selectedDayIdx + 1);
              },
              icon: const Icon(Icons.arrow_forward_rounded, size: 18),
              label: const Text('Посмотреть ДЗ на завтра'),
            ),
          ],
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
    final realLessons = lessons.where((l) => !l.isWindow).toList();
    final doneCount = realLessons.where((l) => _doneHw.contains(l.uid)).length;

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        SizedBox(
          height: 44,
          child: ListView.separated(
            controller: _daysScrollCtrl,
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
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Уроки (${realLessons.length})', style: TextStyle(fontWeight: FontWeight.bold, color: cs.onSurfaceVariant)),
              Text('ДЗ сделано: $doneCount из ${realLessons.length}', style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < lessons.length; i++)
            _buildLessonCard(cs, lessons[i]),
        ],
      ],
    );
  }

  Widget _buildLessonCard(ColorScheme cs, LessonItem lesson) {
    if (lesson.isWindow) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(
          color: cs.tertiaryContainer.withOpacity(0.45),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: cs.tertiary.withOpacity(0.3)),
        ),
        child: Row(
          children: [
            Icon(Icons.grid_view_rounded, color: cs.tertiary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(lesson.subject, style: TextStyle(fontWeight: FontWeight.bold, color: cs.onTertiaryContainer)),
                  Text(lesson.time, style: TextStyle(fontSize: 12, color: cs.onTertiaryContainer.withOpacity(0.8))),
                ],
              ),
            ),
          ],
        ),
      );
    }

    final isDone = _doneHw.contains(lesson.uid);
    final note = _notes[lesson.uid] ?? '';
    final isLink = lesson.homework.contains('http');
    final displayMark = _godMode && lesson.mark.isNotEmpty ? '5' : lesson.mark;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: OpenContainer(
        transitionDuration: const Duration(milliseconds: 580),
        transitionType: ContainerTransitionType.fadeThrough,
        closedColor: isDone ? cs.surfaceContainerLowest : cs.surfaceContainerLow,
        openColor: cs.surface,
        closedElevation: 0,
        closedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        openBuilder: (_, __) {
          final noteCtrl = TextEditingController(text: note);
          return Scaffold(
            appBar: AppBar(title: Text(lesson.subject)),
            body: ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text('${lesson.time} ${lesson.room.isNotEmpty ? "• Каб. ${lesson.room}" : ""}',
                    style: TextStyle(color: cs.primary, fontWeight: FontWeight.w600)),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(24)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Домашнее задание:', style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 8),
                      Text(lesson.homework, style: const TextStyle(fontSize: 16, height: 1.5)),
                      if (isLink) ...[
                        const SizedBox(height: 14),
                        FilledButton.tonalIcon(
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: lesson.homework));
                            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ссылка ЦОК скопирована!')));
                          },
                          icon: const Icon(Icons.copy_rounded),
                          label: const Text('Скопировать ссылку задания'),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: noteCtrl,
                  decoration: InputDecoration(
                    labelText: 'Моя заметка к уроку',
                    prefixIcon: const Icon(Icons.edit_note_rounded),
                    filled: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                  ),
                  onSubmitted: (val) => _saveNote(lesson.uid, val),
                ),
                const SizedBox(height: 10),
                FilledButton(
                  onPressed: () {
                    _saveNote(lesson.uid, noteCtrl.text);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Заметка сохранена')));
                  },
                  child: const Text('Сохранить заметку'),
                ),
              ],
            ),
          );
        },
        closedBuilder: (_, open) => ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          leading: IconButton(
            onPressed: () => _toggleDone(lesson.uid),
            icon: Icon(
              isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: isDone ? cs.primary : cs.onSurfaceVariant,
            ),
          ),
          title: Text(
            '${lesson.num}. ${lesson.subject}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              decoration: isDone ? TextDecoration.lineThrough : null,
              color: isDone ? cs.onSurfaceVariant : null,
            ),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isLink ? 'Интерактивное задание ЦОК (нажми, чтобы скопировать)' : lesson.homework,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (note.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Заметка: $note', style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w600)),
                ),
            ],
          ),
          trailing: displayMark.isNotEmpty
              ? Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: cs.tertiaryContainer, borderRadius: BorderRadius.circular(14)),
                  child: Text(displayMark, style: TextStyle(fontWeight: FontWeight.bold, color: cs.onTertiaryContainer)),
                )
              : const Icon(Icons.chevron_right_rounded),
          onTap: () {
            HapticFeedback.lightImpact();
            open();
          },
        ),
      ),
    );
  }

  void _openWhatIfSheet(SubjectGrades item) {
    HapticFeedback.lightImpact();
    final initialMarks = _godMode ? List<int>.filled(item.marks.isEmpty ? 3 : item.marks.length, 5) : item.marks;
    List<int> tempMarks = List<int>.of(initialMarks);
    final options = List<int>.of([5, 4, 3]);
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final cs = Theme.of(ctx).colorScheme;
          final avgVal = tempMarks.isEmpty ? 0.0 : (tempMarks.reduce((a, b) => a + b) / tempMarks.length);
          final avgStr = tempMarks.isEmpty ? '—' : avgVal.toStringAsFixed(2);
          final tempSubj = SubjectGrades(subject: item.subject, marks: tempMarks);
          final need5 = tempSubj.fivesNeededFor(4.5);
          final need4 = tempSubj.fivesNeededFor(3.5);

          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item.subject, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text('Средний балл за триместр: $avgStr', style: TextStyle(fontSize: 16, color: cs.primary, fontWeight: FontWeight.w700)),
                if (need5 > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('До пятёрки (4.50) нужно пятёрок подряд: $need5', style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
                  ),
                if (need4 > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('До четвёрки (3.50) нужно пятёрок подряд: $need4', style: TextStyle(fontSize: 13, color: cs.error)),
                  ),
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
                      onPressed: () => setModalState(() => tempMarks = List<int>.of(initialMarks)),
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
        final shownMarks = _godMode ? List<int>.filled(item.marks.isEmpty ? 3 : item.marks.length, 5) : item.marks;
        final hasMarks = shownMarks.isNotEmpty;
        final avgVal = hasMarks ? (shownMarks.reduce((a, b) => a + b) / shownMarks.length) : 0.0;
        final avgStr = hasMarks ? avgVal.toStringAsFixed(2) : '—';
        final badgeBg = !hasMarks
            ? cs.surfaceContainerHighest
            : (avgVal >= 4.5
                ? cs.primaryContainer
                : (avgVal >= 3.5 ? cs.secondaryContainer : cs.errorContainer));

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            onTap: () => _openWhatIfSheet(item),
            onLongPress: () {
              HapticFeedback.heavyImpact();
              setState(() => _godMode = !_godMode);
            },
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
                          hasMarks ? 'Оценки: ${shownMarks.join(", ")}' : 'Оценок за триместр нет',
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
