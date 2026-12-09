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
    ];

    final graded = widget.grades.where((g) => g.items.isNotEmpty).toList();
    final totalAvg = _god
        ? '5.00'
        : (graded.isEmpty
            ? '—'
            : (graded.map((g) => g.average).reduce((a, b) => a + b) / graded.length).toStringAsFixed(2));
    final fivesCount = _god
        ? widget.grades.fold<int>(0, (s, g) => s + (g.items.isEmpty ? 2 : g.items.length))
        : widget.grades.fold<int>(0, (s, g) => s + g.items.where((m) => m.value == 5).length);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 34),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 26,
                backgroundColor: cs.primaryContainer,
                child: Text(
                  widget.studentName.isNotEmpty ? widget.studentName[0] : 'У',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: cs.onPrimaryContainer),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.studentName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                    Text('Ульяновская область • 2-й триместр', style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    children: [
                      Text(totalAvg, style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: cs.onPrimaryContainer)),
                      Text('Общий балл', style: TextStyle(fontSize: 11, color: cs.onPrimaryContainer.withOpacity(0.8))),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: cs.secondaryContainer, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    children: [
                      Text('$fivesCount', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: cs.onSecondaryContainer)),
                      Text('Пятёрок', style: TextStyle(fontSize: 11, color: cs.onSecondaryContainer.withOpacity(0.8))),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: cs.tertiaryContainer, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                    children: [
                      Text('${widget.doneHwCount}', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: cs.onTertiaryContainer)),
                      Text('ДЗ сделано', style: TextStyle(fontSize: 11, color: cs.onTertiaryContainer.withOpacity(0.8))),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const Text('Палитра Material You (волна заливки):', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          SizedBox(
            height: 52,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: palette.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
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
                    width: selected ? 92 : 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: item.$1,
                      borderRadius: BorderRadius.circular(24),
                      border: selected ? Border.all(color: cs.onSurface, width: 2.5) : null,
                    ),
                    child: Center(
                      child: selected
                          ? Text(item.$2, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12))
                          : const SizedBox.shrink(),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 14),
          Container(
            decoration: BoxDecoration(color: cs.surfaceContainerHighest.withOpacity(0.45), borderRadius: BorderRadius.circular(22)),
            child: Column(
              children: [
                SwitchListTile(
                  title: const Text('Тёмная тема', style: TextStyle(fontWeight: FontWeight.w600)),
                  secondary: Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
                  value: isDark,
                  onChanged: (_) {
                    HapticFeedback.lightImpact();
                    themeCtrl.toggleTheme(Offset(MediaQuery.of(context).size.width / 2, 120));
                    setState(() {});
                  },
                ),
                Divider(height: 1, indent: 16, endIndent: 16, color: cs.outlineVariant.withOpacity(0.3)),
                SwitchListTile(
                  title: const Text('Живые обои Pixel (печеньки)', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Размытые вращающиеся фигуры Material You'),
                  secondary: const Icon(Icons.blur_on_rounded),
                  value: themeCtrl.liveWallpaper,
                  onChanged: (v) async {
                    HapticFeedback.lightImpact();
                    await themeCtrl.toggleWallpaper(v);
                    setState(() {});
                  },
                ),
                Divider(height: 1, indent: 16, endIndent: 16, color: cs.outlineVariant.withOpacity(0.3)),
                SwitchListTile(
                  title: const Text('Снег при встряхивании', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Потряси телефон — пойдёт снег'),
                  secondary: const Icon(Icons.ac_unit_rounded),
                  value: themeCtrl.shakeSnow,
                  onChanged: (v) async {
                    HapticFeedback.lightImpact();
                    await themeCtrl.toggleShakeSnow(v);
                    setState(() {});
                  },
                ),
                Divider(height: 1, indent: 16, endIndent: 16, color: cs.outlineVariant.withOpacity(0.3)),
                SwitchListTile(
                  title: const Text('Режим отличника (5.00)', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Все оценки превращаются в пятёрки'),
                  secondary: const Icon(Icons.auto_awesome_rounded),
                  value: _god,
                  onChanged: (v) async {
                    HapticFeedback.mediumImpact();
                    setState(() => _god = v);
                    widget.onGodModeChanged(v);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('pref_god_mode', v);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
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
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
                  onPressed: () {
                    Navigator.pop(context);
                    widget.onStartMorphDemo();
                  },
                  icon: const Icon(Icons.timer_rounded, size: 18),
                  label: const Text('Морфинг 15с'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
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
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 46),
                    backgroundColor: cs.errorContainer,
                    foregroundColor: cs.onErrorContainer,
                  ),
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
    );
  }
}
