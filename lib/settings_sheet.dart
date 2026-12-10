import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'auth_screens.dart';
import 'pin_screen.dart';
import 'sgo_api.dart';

class SettingsSheet extends StatefulWidget {
  final String studentName;
  final List<SubjectGrades> grades;
  final int doneHwCount;
  final bool godMode;
  final ValueChanged<bool> onGodModeChanged;
  final VoidCallback onOpenBells;
  final VoidCallback onStartMorphDemo;

  const SettingsSheet({
    super.key,
    required this.studentName,
    required this.grades,
    required this.doneHwCount,
    required this.godMode,
    required this.onGodModeChanged,
    required this.onOpenBells,
    required this.onStartMorphDemo,
  });

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late bool _god;

  @override
  void initState() {
    super.initState();
    _god = widget.godMode;
  }

  Widget _sectionCard(ColorScheme cs, {required IconData icon, required String title, required String subtitle, required List<Widget> children, bool initiallyExpanded = false}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.45),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: cs.outlineVariant.withOpacity(0.3)),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          leading: CircleAvatar(backgroundColor: cs.primaryContainer, child: Icon(icon, color: cs.onPrimaryContainer, size: 20)),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          subtitle: Text(subtitle, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          children: children,
        ),
      ),
    );
  }

  void _showExcuseGenerator() {
    final excuses = [
      'Сетевой город лёг на техработы ровно в тот момент, когда я открыл домашнее задание.',
      'Я всё решил в черновике, но кот решил, что это его новая подстилка.',
      'Ссылка на цифровой урок выдала ошибку, а без неё задание было неполным.',
      'Вчера вечером свет моргнул, и несохранённый файл пропал.',
      'Я сделал задание на следующий урок, перепутав расписание в дневнике.',
    ];
    String current = excuses[Random().nextInt(excuses.length)];
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: const Text('🎲 Генератор отмазок'),
          content: Text('«$current»', style: const TextStyle(fontSize: 15.5, height: 1.4)),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: current));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Скопировано в буфер!')));
              },
              child: const Text('Скопировать'),
            ),
            FilledButton(
              onPressed: () => setDlg(() => current = excuses[Random().nextInt(excuses.length)]),
              child: const Text('Ещё вариант'),
            ),
          ],
        ),
      ),
    );
  }

  void _showFunnyReport(String totalAvg, int fivesCount) {
    final styles = [
      ('📜 Царская грамота', 'Бью челом, государь! Спешу донести до светлых очей Ваших, что в сем триместре в грамоте моей ученической числится средний балл $totalAvg, а пятёрок полновесных стяжал я $fivesCount штук. Слово моё твёрдо!'),
      ('🎩 Светский XIX век', 'Милостивый государь! Позвольте засвидетельствовать моё глубочайшее почтение и уведомить Вас, что на поприще наук я достиг балла $totalAvg, заслужив $fivesCount высших похвал. Честь имею!'),
      ('⚔️ Рыцарский указ', 'Слушайте все, кто в замке! Умом и усердием одолел я все испытания триместра, удержав средний балл $totalAvg и добыв $fivesCount золотых пятёрок. Да будет так!'),
      ('💰 Купеческое слово', 'Почтеннейший! Докладываю без утайки: дело идёт исправно — средний балл вытянул на $totalAvg, да пятёрок в сундук сложил ровно $fivesCount. Слово купеческое!'),
      ('🚩 Советский рапорт', 'Товарищ! Рапортую о выполнении учебного плана: средний балл составляет $totalAvg, получено $fivesCount отличных оценок, выполнено ${widget.doneHwCount} домашних заданий!'),
    ];
    int idx = 0;
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          title: Text(styles[idx].$1),
          content: Text('«${styles[idx].$2}»', style: const TextStyle(fontSize: 15.5, height: 1.4)),
          actions: [
            TextButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: styles[idx].$2));
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Грамота скопирована!')));
              },
              child: const Text('Скопировать'),
            ),
            FilledButton(
              onPressed: () => setDlg(() => idx = (idx + 1) % styles.length),
              child: const Text('Другой слог'),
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
    final palette = [
      (const Color(0xFF3B5BA9), 'Индиго'),
      (const Color(0xFF2D6A4F), 'Изумруд'),
      (const Color(0xFF6B4FA8), 'Аметист'),
      (const Color(0xFF9C4138), 'Терракот'),
      (const Color(0xFF006874), 'Бирюза'),
      (const Color(0xFF8C5000), 'Янтарь'),
      (const Color(0xFFAD1457), 'Рубин'),
      (const Color(0xFF2E7D32), 'Хвоя'),
    ];

    final graded = widget.grades.where((g) => g.items.isNotEmpty).toList();
    final totalAvg = _god ? '5.00' : (graded.isEmpty ? '—' : (graded.map((g) => g.average).reduce((a, b) => a + b) / graded.length).toStringAsFixed(2));
    final fivesCount = _god
        ? widget.grades.fold<int>(0, (s, g) => s + (g.items.isEmpty ? 2 : g.items.length))
        : widget.grades.fold<int>(0, (s, g) => s + g.items.where((m) => m.value == 5).length);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: cs.primaryContainer,
                child: Text(widget.studentName.isNotEmpty ? widget.studentName[0] : 'У', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: cs.onPrimaryContainer)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.studentName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    Text('Регион ${themeCtrl.regionCode} • ${themeCtrl.regionName}', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(20)),
                  child: Column(children: [
                    Text(totalAvg, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: cs.onPrimaryContainer)),
                    Text('Общий балл', style: TextStyle(fontSize: 11, color: cs.onPrimaryContainer.withOpacity(0.8))),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: cs.secondaryContainer, borderRadius: BorderRadius.circular(20)),
                  child: Column(children: [
                    Text('$fivesCount', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: cs.onSecondaryContainer)),
                    Text('Пятёрок', style: TextStyle(fontSize: 11, color: cs.onSecondaryContainer.withOpacity(0.8))),
                  ]),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: cs.tertiaryContainer, borderRadius: BorderRadius.circular(20)),
                  child: Column(children: [
                    Text('${widget.doneHwCount}', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: cs.onTertiaryContainer)),
                    Text('ДЗ сделано', style: TextStyle(fontSize: 11, color: cs.onTertiaryContainer.withOpacity(0.8))),
                  ]),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _sectionCard(
            cs,
            icon: Icons.palette_rounded,
            title: 'Кастом',
            subtitle: 'Палитры, тема, размытие и живые обои',
            initiallyExpanded: true,
            children: [
              SizedBox(
                height: 48,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: palette.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final item = palette[idx];
                    final selected = themeCtrl.seed.value == item.$1.value;
                    return GestureDetector(
                      onTapDown: (d) {
                        HapticFeedback.selectionClick();
                        themeCtrl.setSeed(item.$1, d.globalPosition);
                        setState(() {});
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutBack,
                        width: selected ? 88 : 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: item.$1,
                          borderRadius: BorderRadius.circular(22),
                          border: selected ? Border.all(color: cs.onSurface, width: 2.5) : null,
                        ),
                        child: Center(
                          child: selected ? Text(item.$2, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11.5)) : const SizedBox.shrink(),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                title: const Text('Тёмная тема', style: TextStyle(fontWeight: FontWeight.w600)),
                secondary: Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
                value: isDark,
                onChanged: (_) {
                  themeCtrl.toggleTheme(Offset(MediaQuery.of(context).size.width / 2, 120));
                  setState(() {});
                },
              ),
              SwitchListTile(
                title: const Text('Размытие фона (Blur)', style: TextStyle(fontWeight: FontWeight.w600)),
                secondary: const Icon(Icons.lens_blur_rounded),
                value: themeCtrl.glassBlur,
                onChanged: (v) async {
                  await themeCtrl.setBoolPref('pref_glass_blur', v);
                  setState(() {});
                },
              ),
              SwitchListTile(
                title: const Text('Живые обои Pixel (печеньки)', style: TextStyle(fontWeight: FontWeight.w600)),
                secondary: const Icon(Icons.blur_on_rounded),
                value: themeCtrl.liveWallpaper,
                onChanged: (v) async {
                  await themeCtrl.setBoolPref('pref_live_wallpaper', v);
                  setState(() {});
                },
              ),
              SwitchListTile(
                title: const Text('Тактильная вибрация (Haptics)', style: TextStyle(fontWeight: FontWeight.w600)),
                secondary: const Icon(Icons.vibration_rounded),
                value: themeCtrl.hapticsEnabled,
                onChanged: (v) async {
                  await themeCtrl.setBoolPref('pref_haptics', v);
                  setState(() {});
                },
              ),
            ],
          ),
          _sectionCard(
            cs,
            icon: Icons.school_rounded,
            title: 'Учение',
            subtitle: 'Регион, целевой балл, звонки и отчёт',
            children: [
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                tileColor: cs.secondaryContainer.withOpacity(0.55),
                leading: const Icon(Icons.public_rounded),
                title: const Text('Регион России', style: TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${themeCtrl.regionCode} • ${themeCtrl.regionName}'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => showRegionPickerSheet(context, () => setState(() {})),
              ),
              const SizedBox(height: 8),
              Text('Целевой средний балл: ${themeCtrl.targetAvg.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.w700)),
              Slider(
                value: themeCtrl.targetAvg,
                min: 3.50,
                max: 4.80,
                divisions: 13,
                label: themeCtrl.targetAvg.toStringAsFixed(2),
                onChanged: (v) async {
                  await themeCtrl.setTargetAvg(double.parse(v.toStringAsFixed(2)));
                  setState(() {});
                },
              ),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
                      onPressed: () {
                        Navigator.pop(context);
                        widget.onOpenBells();
                      },
                      icon: const Icon(Icons.notifications_active_rounded, size: 18),
                      label: const Text('Звонки'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
                      onPressed: () {
                        final report = '📊 Мои успехи в YouSchool:\n• Общий средний балл: $totalAvg\n• Пятёрок за триместр: $fivesCount\n• Выполнено ДЗ: ${widget.doneHwCount}';
                        Clipboard.setData(ClipboardData(text: report));
                        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Сводка успеваемости скопирована!')));
                      },
                      icon: const Icon(Icons.share_rounded, size: 18),
                      label: const Text('Отчёт'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          _sectionCard(
            cs,
            icon: Icons.emoji_emotions_rounded,
            title: 'Смешнявки',
            subtitle: 'Пятёрки 5.00, снег, отмазки и грамоты успехов',
            children: [
              SwitchListTile(
                title: const Text('Режим отличника (5.00)', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Превращает все оценки в пятёрки'),
                secondary: const Icon(Icons.auto_awesome_rounded),
                value: _god,
                onChanged: (v) async {
                  setState(() => _god = v);
                  widget.onGodModeChanged(v);
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setBool('pref_god_mode', v);
                },
              ),
              SwitchListTile(
                title: const Text('Снег при встряхивании ❄️', style: TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text('Потряси телефон — пойдёт снег'),
                secondary: const Icon(Icons.ac_unit_rounded),
                value: themeCtrl.shakeSnow,
                onChanged: (v) async {
                  await themeCtrl.setBoolPref('pref_shake_snow', v);
                  setState(() {});
                },
              ),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
                      onPressed: _showExcuseGenerator,
                      icon: const Icon(Icons.casino_rounded, size: 18),
                      label: const Text('Отмазка'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 46)),
                      onPressed: () => _showFunnyReport(totalAvg, fivesCount),
                      icon: const Icon(Icons.history_edu_rounded, size: 18),
                      label: const Text('Успехи 📜'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton.tonalIcon(
                style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 46)),
                onPressed: () {
                  Navigator.pop(context);
                  widget.onStartMorphDemo();
                },
                icon: const Icon(Icons.timer_rounded, size: 18),
                label: const Text('Тест морфинга фигур (15 сек)'),
              ),
            ],
          ),
          _sectionCard(
            cs,
            icon: Icons.security_rounded,
            title: 'Система',
            subtitle: 'PIN-код и выход из аккаунта',
            children: [
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(minimumSize: const Size(0, 46)),
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.push(context, MaterialPageRoute(builder: (_) => const PinScreen(isSetup: true)));
                      },
                      icon: const Icon(Icons.pin_rounded, size: 18),
                      label: const Text('Сменить PIN'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 46), backgroundColor: cs.errorContainer, foregroundColor: cs.onErrorContainer),
                      onPressed: () async {
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.remove('user_pin');
                        await prefs.remove('diary_json');
                        SgoApi.rawDiaryJson = '';
                        if (!context.mounted) return;
                        Navigator.pop(context);
                        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
                      },
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Выйти'),
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Center(child: Text('YouSchool • Material 3 Expressive', style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant))),
        ],
      ),
    );
  }
}
