import 'sgo_sync.dart';
import 'auth_screens.dart';
import 'expressive_nav.dart';
import 'dashboard_screen.dart';
import 'pixel_fx.dart';
import 'snow_shake.dart';
import 'expressive_loader.dart';
import 'pixel_wave_bar.dart';
import 'settings_sheet.dart';
import 'calendar_screen.dart';
import 'lesson_detail_screen.dart';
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
  final PageController _pageCtrl = PageController();
  int _selectedDayIdx = 0;
  int _todayDayIdx = 0;
  int _animEpoch = 0;
  final ScrollController _daysScrollCtrl = ScrollController();
  late AnimationController _gearCtrl;
  late AnimationController _themeIconCtrl;
  Timer? _clockTimer;
  bool _loadingDiary = true;
  bool _godMode = false;
  bool _onlyNeedBoost = false;
  int _confettiTick = 0;
  int _demoMorphSeconds = 0;
  String _studentName = 'Ученик';
  String _lastSync = '';
  bool _syncing = false;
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
      _godMode = prefs.getBool('pref_god_mode') ?? false;
      _notes = Map<String, String>.from(json.decode(notesRaw));
      if (payload != null) {
        _studentName = payload.studentName;
        _days = payload.days;
        _subjectGrades = payload.subjectGrades;
        _todayDayIdx = payload.todayIndex;
        _selectedDayIdx = payload.todayIndex;
      }
      _loadingDiary = false;
      _animEpoch++;
    });
    _jumpToDay(_selectedDayIdx);
  }

  void _jumpToDay(int index) {
    setState(() {
      _selectedDayIdx = index;
      _animEpoch++;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_daysScrollCtrl.hasClients) {
        final offset = (index * 112.0 - 80.0).clamp(0.0, _daysScrollCtrl.position.maxScrollExtent);
        _daysScrollCtrl.animateTo(offset, duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);
      }
    });
  }

  Future<void> _toggleDone(String uid) async {
    HapticFeedback.mediumImpact();
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_doneHw.contains(uid)) {
        _doneHw.remove(uid);
      } else {
        _doneHw.add(uid);
      }
    });
    await prefs.setStringList('done_hw', _doneHw.toList());
    if (_days.isNotEmpty) {
      final cur = _days[_selectedDayIdx.clamp(0, _days.length - 1)].lessons.where((l) => !l.isWindow).toList();
      if (cur.isNotEmpty && cur.every((l) => _doneHw.contains(l.uid))) setState(() => _confettiTick++);
    }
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

  void _quickNoteDialog(LessonItem lesson) {
    HapticFeedback.lightImpact();
    final ctrl = TextEditingController(text: _notes[lesson.uid] ?? '');
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        title: Text('Заметка • ${lesson.subject}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(
            hintText: 'Например: взять циркуль',
            filled: true,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          IconButton(tooltip: 'Поиск', onPressed: () { HapticFeedback.lightImpact(); _openSearchSheet(); }, icon: const Icon(Icons.search_rounded)),
          IconButton(tooltip: 'Обновить', onPressed: () { HapticFeedback.lightImpact(); Navigator.push(context, MaterialPageRoute(builder: (_) => const EsiaWebViewScreen())); }, icon: const Icon(Icons.sync_rounded)),
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: () {
              _saveNote(lesson.uid, ctrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    _daysScrollCtrl.dispose();
    _gearCtrl.dispose();
    _themeIconCtrl.dispose();
    _pageCtrl.dispose();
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

  String _greetingText() {
    final h = DateTime.now().hour;
    final firstName = _studentName.split(' ').last;
    if (h < 12) return 'Доброе утро, $firstName';
    if (h < 18) return 'Добрый день, $firstName';
    return 'Добрый вечер, $firstName';
  }

  void _openSearchSheet() {
    String q = '';
    showPixelSheet(
      context: context,
      isScrollControlled: true,
      
      
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final cs = Theme.of(ctx).colorScheme;
          final hits = <(String, LessonItem)>[];
          if (q.trim().isNotEmpty) {
            final low = q.toLowerCase();
            for (final d in _days) {
              for (final l in d.lessons) {
                if (l.isWindow) continue;
                final note = _notes[l.uid] ?? '';
                if (l.subject.toLowerCase().contains(low) || l.homework.toLowerCase().contains(low) || l.topic.toLowerCase().contains(low) || note.toLowerCase().contains(low)) {
                  hits.add((d.label, l));
                }
              }
            }
          }
          return SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.72,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
              child: Column(
                children: [
                  TextField(
                    autofocus: true,
                    onChanged: (v) => setModal(() => q = v),
                    decoration: InputDecoration(
                      hintText: 'Поиск: параграф, ЦОК, предмет...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(22), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: q.trim().isEmpty
                        ? Center(child: Text('Введи слово для поиска', style: TextStyle(color: cs.onSurfaceVariant)))
                        : (hits.isEmpty
                            ? const Center(child: Text('Ничего не найдено'))
                            : ListView.builder(
                                itemCount: hits.length,
                                itemBuilder: (_, i) {
                                  final h = hits[i];
                                  return Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(18)),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('${h.$1} • ${h.$2.subject}', style: TextStyle(fontWeight: FontWeight.bold, color: cs.primary, fontSize: 13)),
                                        const SizedBox(height: 4),
                                        Text(h.$2.homework, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14)),
                                      ],
                                    ),
                                  );
                                },
                              )),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openBellsSheet() {
    HapticFeedback.lightImpact();
    final todayLessons = (_days.isNotEmpty && _todayDayIdx < _days.length) ? _days[_todayDayIdx].lessons : <LessonItem>[];
    showPixelSheet(
      context: context,
      
      
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return Padding(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Звонки на сегодня', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              if (todayLessons.isEmpty)
                const Text('На сегодня звонков нет')
              else
                for (var l in todayLessons)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(color: cs.surfaceContainerHighest.withOpacity(0.5), borderRadius: BorderRadius.circular(16)),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('${l.num}. ${l.subject}', style: const TextStyle(fontWeight: FontWeight.w600)),
                        Text(l.time, style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
            ],
          ),
        );
      },
    );
  }

  void _openSettings() {
    HapticFeedback.lightImpact();
    _gearCtrl.forward(from: 0.0);
    showPixelSheet(
      context: context,
      isScrollControlled: true,
      
      
      builder: (_) => SettingsSheet(
        studentName: _studentName,
        grades: _subjectGrades,
        doneHwCount: _doneHw.length,
        godMode: _godMode,
        onGodModeChanged: (v) => setState(() => _godMode = v),
        onOpenBells: _openBellsSheet,
        onStartMorphDemo: () => setState(() {
          _tab = 1;
          _demoMorphSeconds = 15;
          _pageCtrl.jumpToPage(1);
        }),
      ),
    );
  }

  Widget _buildFloatingNav(ColorScheme cs) {
    final items = [
      (Icons.dashboard_outlined, Icons.dashboard_rounded, 'Дневник'),
      (Icons.calendar_month_outlined, Icons.calendar_month_rounded, 'Календарь'),
      (Icons.grade_outlined, Icons.grade_rounded, 'Оценки'),
    ];
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 6, 16, 12),
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: cs.surfaceContainerHigh,
          borderRadius: BorderRadius.circular(32),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.12), blurRadius: 18, offset: const Offset(0, 6))],
        ),
        child: Row(
          children: [
            for (int i = 0; i < items.length; i++)
              Expanded(
                child: GestureDetector(
                  onTap: () {
                    if (_tab == i) return;
                    HapticFeedback.selectionClick();
                    setState(() {
                      _tab = i;
                      _animEpoch++;
                    });
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _tab == i ? cs.secondaryContainer : Colors.transparent,
                      borderRadius: BorderRadius.circular(26),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_tab == i ? items[i].$2 : items[i].$1,
                            color: _tab == i ? cs.onSecondaryContainer : cs.onSurfaceVariant, size: 22),
                        const SizedBox(width: 5),
                        Text(items[i].$3,
                            style: TextStyle(
                                fontWeight: _tab == i ? FontWeight.bold : FontWeight.w500,
                                color: _tab == i ? cs.onSecondaryContainer : cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _lessonTimeLabel(LessonItem l) {
    const bells = {
      1: '08:00 — 08:40',
      2: '08:50 — 09:30',
      3: '09:45 — 10:25',
      4: '10:40 — 11:20',
      5: '11:35 — 12:15',
      6: '12:25 — 13:05',
      7: '13:15 — 13:55',
      8: '14:05 — 14:45',
    };
    return bells[l.number] ?? '${l.number}-й урок';
  }

  Future<void> _silentAutoSync() async {
    if (_syncing || !mounted) return;
    setState(() => _syncing = true);
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _lastSync = prefs.getString('last_sync_time') ?? '');
    final ok = await SgoBackgroundSync.refreshDiary(context, studentName: _studentName);
    if (ok && mounted) {
      await _loadAll();
      final p2 = await SharedPreferences.getInstance();
      if (mounted) setState(() => _lastSync = p2.getString('last_sync_time') ?? '');
    }
    if (mounted) setState(() => _syncing = false);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = themeCtrl.mode == ThemeMode.dark;

    return Scaffold(
      extendBody: true,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('YOUSchool', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 21, letterSpacing: -0.5)),
            Text(_greetingText(), style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ],
        ),
        actions: [
          if (_tab == 0 && _selectedDayIdx != _todayDayIdx && _days.isNotEmpty)
            FilledButton.tonal(
              style: FilledButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12), minimumSize: const Size(0, 34)),
              onPressed: () {
                HapticFeedback.selectionClick();
                _jumpToDay(_todayDayIdx);
              },
              child: const Text('Сегодня', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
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
                      child: Transform.rotate(angle: 0.35 * (4 * t * (1 - t)), child: const Icon(Icons.dark_mode_rounded)),
                    );
                  } else {
                    final curve = Curves.easeOutCubic.transform(t.clamp(0.0, 1.0));
                    return Transform.rotate(angle: curve * 6.28318, child: const Icon(Icons.light_mode_rounded));
                  }
                },
              ),
            ),
          ),
          IconButton(
            onPressed: _openSettings,
            icon: RotationTransition(
              turns: Tween(begin: 0.0, end: 1.0).animate(CurvedAnimation(parent: _gearCtrl, curve: Curves.easeOutCubic)),
              child: const Icon(Icons.settings_rounded),
            ),
          ),
        ],
      ),
      body: Stack(
        children: [
          PixelShapesWallpaper(enabled: themeCtrl.liveWallpaper),
          _loadingDiary
              ? const Center(child: ExpressiveLoadingIndicator(size: 72, label: 'Загружаем дневник...'))
              : PageView(
                  controller: _pageCtrl,
                  physics: const BouncingScrollPhysics(),
                  onPageChanged: (idx) {
                    if (themeCtrl.hapticsEnabled) HapticFeedback.selectionClick();
                    setState(() => _tab = idx);
                  },
                  children: [
                    DashboardScreen(
                      studentName: _studentName,
                      onOpenDiary: () {
                        setState(() => _tab = 1);
                        _pageCtrl.animateToPage(1, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
                      },
                    ),
                    _buildToday(cs),
                    _buildSubjectsGrades(cs),
                    CalendarScreen(
                      loadedDays: _days,
                      onSelectDayIndex: (idx) {
                        setState(() {
                          _selectedDayIdx = idx;
                          _tab = 1;
                        });
                        _pageCtrl.animateToPage(1, duration: const Duration(milliseconds: 420), curve: Curves.easeOutCubic);
                      },
                    ),
                  ],
                ),
          CelebrationBurst(triggerTick: _confettiTick),
          ShakeSnowOverlay(enabled: themeCtrl.shakeSnow),
        ],
      ),
      bottomNavigationBar: themeCtrl.navOnTop ? null : ExpressiveFloatingPill(
        currentIndex: _tab,
        hwLeftCount: _days.isEmpty ? 0 : _days[_selectedDayIdx.clamp(0, _days.length - 1)].lessons.where((l) => !l.isWindow && !_doneHw.contains(l.uid)).length,
        onSelect: (i) {
          setState(() => _tab = i);
          _pageCtrl.animateToPage(i, duration: const Duration(milliseconds: 440), curve: Curves.easeOutCubic);
        },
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
            badge = leftSec <= 60 ? 'ФИНИШНАЯ ПРЯМАЯ!' : (leftMin <= 5 ? 'Скоро перемена!' : 'Сейчас идёт');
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
            badge = waitSec <= 60 ? 'ЗВОНОК ЧЕРЕЗ СЕКУНДЫ!' : (i == 0 ? 'До начала уроков' : 'Перемена • Следующий');
            title = lessons[i].subject;
            subtitle = lessons[i].time;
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
        badge = 'Уроки на сегодня закончились 🎉';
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
              Flexible(child: Text(badge, style: TextStyle(color: cs.onPrimaryContainer, fontWeight: FontWeight.w700, fontSize: 13))),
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
          Text(subtitle.contains('http') ? 'Прикреплено задание ЦОК' : subtitle,
              maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(color: cs.onPrimaryContainer.withOpacity(0.85))),
          if (progress != null) ...[
            const SizedBox(height: 14),
            PixelWavyProgressBar(progress: progress, color: cs.primary, trackColor: cs.onPrimaryContainer.withOpacity(0.22)),
          ],
          if (showTomorrowBtn) ...[
            const SizedBox(height: 14),
            FilledButton.icon(
              onPressed: () => _jumpToDay(_selectedDayIdx + 1),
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
          child: FilledButton(
            onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen())),
            child: const Text('Войти заново через Госуслуги'),
          ),
        ),
      );
    }

    final currentDay = _days[_selectedDayIdx.clamp(0, _days.length - 1)];
    final lessons = currentDay.lessons;
    final realLessons = lessons.where((l) => !l.isWindow).toList();
    final doneCount = realLessons.where((l) => _doneHw.contains(l.uid)).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 96),
      children: [
        SizedBox(
          height: 44,
          child: ListView.separated(
            controller: _daysScrollCtrl,
            scrollDirection: Axis.horizontal,
            itemCount: _days.length,
            separatorBuilder: (_, __) => const SizedBox(width: 5),
            itemBuilder: (_, idx) {
              final sel = idx == _selectedDayIdx;
              return ChoiceChip(
                label: Text(_days[idx].label, style: TextStyle(fontWeight: sel ? FontWeight.bold : FontWeight.normal)),
                selected: sel,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  setState(() {
                    _selectedDayIdx = idx;
                    _animEpoch++;
                  });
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
          Padding(
            padding: const EdgeInsets.only(bottom: 10, left: 4),
            child: Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 15, color: cs.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Самое главное • ${currentDay.label} • Осталось ДЗ: ${realLessons.length - doneCount}',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
          _buildLiveHeroCard(cs, lessons),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Уроки (${realLessons.length}) • Свайп: ДЗ / Заметка', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: cs.onSurfaceVariant)),
              Text('$doneCount / ${realLessons.length}', style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < lessons.length; i++)
            TweenAnimationBuilder<double>(
              key: ValueKey('${_animEpoch}_${lessons[i].uid}_$i'),
              tween: Tween(begin: 0.0, end: 1.0),
              duration: Duration(milliseconds: 320 + (i * 55).clamp(0, 350)),
              curve: Curves.easeOutCubic,
              builder: (_, val, child) => Transform.translate(
                offset: Offset(0, 18 * (1 - val)),
                child: Opacity(opacity: val.clamp(0.0, 1.0), child: child),
              ),
              child: _buildLessonCard(cs, lessons[i]),
            ),
        ],
      ],
    );
  }

  Widget _buildLessonCard(ColorScheme cs, LessonItem lesson) {
    if (lesson.isWindow) {
      return Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(color: cs.tertiaryContainer.withOpacity(0.45), borderRadius: BorderRadius.circular(22)),
        child: Row(
          children: [
            Icon(Icons.grid_view_rounded, color: cs.tertiary),
            const SizedBox(width: 14),
            Text(lesson.subject, style: TextStyle(fontWeight: FontWeight.bold, color: cs.onTertiaryContainer)),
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
      child: Dismissible(
        key: ValueKey('swipe_${lesson.uid}'),
        confirmDismiss: (dir) async {
          if (dir == DismissDirection.startToEnd) {
            await _toggleDone(lesson.uid);
          } else {
            _quickNoteDialog(lesson);
          }
          return false;
        },
        background: Container(
          alignment: Alignment.centerLeft,
          padding: const EdgeInsets.only(left: 22),
          decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(24)),
          child: Icon(Icons.check_circle_rounded, color: cs.onPrimaryContainer),
        ),
        secondaryBackground: Container(
          alignment: Alignment.centerRight,
          padding: const EdgeInsets.only(right: 22),
          decoration: BoxDecoration(color: cs.tertiaryContainer, borderRadius: BorderRadius.circular(24)),
          child: Icon(Icons.edit_note_rounded, color: cs.onTertiaryContainer),
        ),
        child: OpenContainer(
          transitionDuration: const Duration(milliseconds: 580),
          transitionType: ContainerTransitionType.fadeThrough,
          closedColor: isDone ? cs.surfaceContainerLowest : cs.surfaceContainerLow,
          openColor: cs.surface,
          closedElevation: 0,
          closedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          openBuilder: (_, __) => LessonDetailScreen(
            lesson: lesson,
            dayTitle: _days[_selectedDayIdx.clamp(0, _days.length - 1)].label,
            initialNote: note,
            isDone: isDone,
            godMode: _godMode,
            onToggleDone: () => _toggleDone(lesson.uid),
            onSaveNote: (val) => _saveNote(lesson.uid, val),
          ),
          closedBuilder: (_, open) => ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            leading: IconButton(
              onPressed: () => _toggleDone(lesson.uid),
              icon: Icon(isDone ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: isDone ? cs.primary : cs.onSurfaceVariant),
            ),
            title: Text('${lesson.num}. ${lesson.subject}',
                style: TextStyle(fontWeight: FontWeight.bold, decoration: isDone ? TextDecoration.lineThrough : null)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isLink ? 'Интерактивное задание ЦОК' : lesson.homework, maxLines: 1, overflow: TextOverflow.ellipsis),
                if (note.isNotEmpty) Text('Заметка: $note', style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w600)),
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
      ),
    );
  }

  void _openWhatIf(SubjectGrades item) {
    HapticFeedback.lightImpact();
    final initList = _godMode
        ? List<WeightedMark>.filled(item.items.isEmpty ? 3 : item.items.length, WeightedMark(value: 5, weight: 10, date: ''))
        : item.items;
    List<WeightedMark> temp = List<WeightedMark>.of(initList);
    final gradesList = List<int>.of([5, 4, 3]);
    showPixelSheet(
      context: context,
      
      
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) {
          final cs = Theme.of(ctx).colorScheme;
          final subj = SubjectGrades(subject: item.subject, items: temp);
          final avgStr = temp.isEmpty ? '—' : subj.average.toStringAsFixed(2);
          final need5 = subj.fivesNeededFor(4.5);
          final need4 = subj.fivesNeededFor(3.5);
          return Padding(
            padding: const EdgeInsets.fromLTRB(24, 6, 24, 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(item.subject, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800), textAlign: TextAlign.center),
                const SizedBox(height: 6),
                Text('Средний балл 2-го триместра: $avgStr', style: TextStyle(fontSize: 16, color: cs.primary, fontWeight: FontWeight.bold)),
                if (need5 > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text('До пятёрки (4.50) нужно пятёрок (×10): $need5', style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
                  ),
                if (need4 > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text('До четвёрки (3.50) нужно пятёрок (×10): $need4', style: TextStyle(fontSize: 13, color: cs.error)),
                  ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  children: temp.isEmpty
                      ? [const Text('Оценок пока нет')]
                      : temp.map((m) => Chip(label: Text('${m.value} (×${m.weight})', style: const TextStyle(fontWeight: FontWeight.bold)))).toList(),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final g in gradesList)
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: FilledButton(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            setModal(() => temp.add(WeightedMark(value: g, weight: 10, date: '')));
                          },
                          child: Text('+$g'),
                        ),
                      ),
                    OutlinedButton(
                      onPressed: () => setModal(() => temp = List<WeightedMark>.of(initList)),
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
    if (_subjectGrades.isEmpty) return const Center(child: Text('Оценки по предметам пока не загружены'));
    final graded = _subjectGrades.where((g) => g.items.isNotEmpty).toList();
    final overall = _godMode
        ? '5.00'
        : (graded.isEmpty ? '—' : (graded.map((g) => g.average).reduce((a, b) => a + b) / graded.length).toStringAsFixed(2));

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 96),
      children: [
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(24)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Средний балл за 2-й триместр', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: cs.onPrimaryContainer)),
                  Text('Нажми на предмет для расчёта «Что если?»', style: TextStyle(fontSize: 11.5, color: cs.onPrimaryContainer.withOpacity(0.8))),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(16)),
                child: Text(overall, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: cs.onPrimary)),
              ),
            ],
          ),
        ),
        Padding(padding: const EdgeInsets.only(bottom: 12), child: Row(children: [ChoiceChip(label: const Text("Все предметы"), selected: !_onlyNeedBoost, onSelected: (_) => setState(() => _onlyNeedBoost = false)), const SizedBox(width: 8), ChoiceChip(label: const Text("Где подтянуть"), selected: _onlyNeedBoost, onSelected: (_) => setState(() => _onlyNeedBoost = true))])), for (int idx = 0; idx < _subjectGrades.length; idx++) if (!_onlyNeedBoost || (_subjectGrades[idx].items.isNotEmpty && _subjectGrades[idx].average < 4.5))
          Builder(builder: (_) {
            final item = _subjectGrades[idx];
            final shown = _godMode
                ? List<WeightedMark>.filled(item.items.isEmpty ? 3 : item.items.length, WeightedMark(value: 5, weight: 10, date: ''))
                : item.items;
            final avgVal = _godMode ? 5.0 : item.average;
            final avgStr = shown.isEmpty ? '—' : avgVal.toStringAsFixed(2);
            final badgeBg = shown.isEmpty
                ? cs.surfaceContainerHighest
                : (avgVal >= 4.5 ? cs.primaryContainer : (avgVal >= 3.5 ? cs.secondaryContainer : cs.errorContainer));

            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: InkWell(
                onTap: () => _openWhatIf(item),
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
                              shown.isEmpty ? 'Оценок пока нет' : 'Оценки: ${shown.map((m) => "${m.value}(×${m.weight})").join(", ")}',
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
          }),
      ],
    );
  }
}
