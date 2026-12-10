import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'main.dart';
import 'auth_screens.dart';
import 'pin_screen.dart';
import 'sgo_api.dart';
import 'expressive_nav.dart';
import 'appearance_sheet.dart';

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
  Future<void> _openExternal(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Widget _modePill(ColorScheme cs, {required IconData icon, required String title, required String sub, required bool active, required VoidCallback onTap}) {
    final bg = active ? cs.primaryContainer : cs.surfaceContainerLow;
    final fg = active ? cs.onPrimaryContainer : cs.onSurface;
    return Expanded(
      child: BouncyPress(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: active ? cs.primary.withOpacity(0.45) : cs.outlineVariant.withOpacity(0.25)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: active ? cs.primary : cs.surfaceContainerHighest,
                child: Icon(icon, size: 17, color: active ? cs.onPrimary : cs.onSurfaceVariant),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13, color: fg)),
                    Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 10.5, color: fg.withOpacity(0.75))),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tile(ColorScheme cs, {required IconData icon, required String title, required String subtitle, required VoidCallback onTap}) {
    return Expanded(
      child: BouncyPress(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: cs.outlineVariant.withOpacity(0.28)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: cs.onPrimaryContainer, size: 21),
              ),
              const SizedBox(height: 12),
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 2),
              Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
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
    final dots = [const Color(0xFF3B5BA9), const Color(0xFF2D6A4F), const Color(0xFF8C5000), const Color(0xFFAD1457)];

    final graded = widget.grades.where((g) => g.items.isNotEmpty).toList();
    final totalAvg = graded.isEmpty ? '—' : (graded.map((g) => g.average).reduce((a, b) => a + b) / graded.length).toStringAsFixed(2);
    final fivesCount = widget.grades.fold<int>(0, (s, g) => s + g.items.where((m) => m.value == 5).length);

    final tgUrl = ['https:', '', 't.me', 'YouSchoolMD3'].join('/');
    final repoUrl = ['https:', '', 'github.com', 'tajmanovmakar-droid', 'schoolyou-73'].join('/');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [cs.primaryContainer, cs.secondaryContainer]),
              borderRadius: BorderRadius.circular(28),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: cs.primary,
                      child: Text(widget.studentName.isNotEmpty ? widget.studentName[0] : 'У', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: cs.onPrimary)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.studentName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: cs.onPrimaryContainer)),
                          Text('Средний балл: $totalAvg • Пятёрок: $fivesCount • Регион ${themeCtrl.regionCode}', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: cs.onPrimaryContainer.withOpacity(0.8))),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () {
                        themeCtrl.toggleTheme(Offset(MediaQuery.of(context).size.width / 2, 120));
                        setState(() {});
                      },
                      icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 46), backgroundColor: const Color(0xFF1982D8), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                        onPressed: () => _openExternal(tgUrl),
                        icon: const Icon(Icons.send_rounded, size: 17),
                        label: const Text('Канал TG', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 46), backgroundColor: const Color(0xFFEF6C00), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
                        onPressed: () => _openExternal(repoUrl),
                        icon: const Icon(Icons.code_rounded, size: 17),
                        label: const Text('Исходники', style: TextStyle(fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _modePill(
                cs,
                icon: Icons.visibility_off_rounded,
                title: 'Анти-палево',
                sub: themeCtrl.stealthBlur ? 'Скрывает 2 и 3' : 'Выкл',
                active: themeCtrl.stealthBlur,
                onTap: () async {
                  await themeCtrl.setBoolPref('pref_stealth_blur', !themeCtrl.stealthBlur);
                  setState(() {});
                },
              ),
              const SizedBox(width: 8),
              _modePill(
                cs,
                icon: Icons.ac_unit_rounded,
                title: 'Зимний снег ❄️',
                sub: themeCtrl.shakeSnow ? 'По тряске' : 'Выкл',
                active: themeCtrl.shakeSnow,
                onTap: () async {
                  await themeCtrl.setBoolPref('pref_shake_snow', !themeCtrl.shakeSnow);
                  setState(() {});
                },
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _modePill(
                cs,
                icon: Icons.blur_on_rounded,
                title: 'Обои Pixel',
                sub: themeCtrl.liveWallpaper ? 'Активны' : 'Выкл',
                active: themeCtrl.liveWallpaper,
                onTap: () async {
                  await themeCtrl.setBoolPref('pref_live_wallpaper', !themeCtrl.liveWallpaper);
                  setState(() {});
                },
              ),
              const SizedBox(width: 8),
              _modePill(
                cs,
                icon: Icons.battery_saver_rounded,
                title: 'Эко-режим',
                sub: themeCtrl.batterySaver ? 'Экономия АКБ' : 'Выкл',
                active: themeCtrl.batterySaver,
                onTap: () async {
                  await themeCtrl.setBoolPref('pref_battery_saver', !themeCtrl.batterySaver);
                  setState(() {});
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(24), border: Border.all(color: cs.outlineVariant.withOpacity(0.28))),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Целевой средний балл', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(color: cs.secondaryContainer, borderRadius: BorderRadius.circular(12)),
                      child: Text(themeCtrl.targetAvg.toStringAsFixed(2), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: cs.onSecondaryContainer)),
                    ),
                  ],
                ),
                Slider(
                  value: themeCtrl.targetAvg,
                  min: 3.50,
                  max: 4.80,
                  divisions: 13,
                  onChanged: (v) async {
                    await themeCtrl.setTargetAvg(double.parse(v.toStringAsFixed(2)));
                    setState(() {});
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          BouncyPress(
            onTap: () => showPixelSheet(context: context, builder: (_) => AppearanceSheet(onStartMorphDemo: widget.onStartMorphDemo)),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(24), border: Border.all(color: cs.outlineVariant.withOpacity(0.28))),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Оформление MD3', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                        Text('Свои цвета, шрифт, масштаб и расположение', style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  Row(
                    children: dots.map((c) {
                      return GestureDetector(
                        onTapDown: (d) {
                          themeCtrl.setSeed(c, d.globalPosition);
                          setState(() {});
                        },
                        child: Container(
                          width: 18,
                          height: 18,
                          margin: const EdgeInsets.only(left: 5),
                          decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: themeCtrl.seed.value == c.value ? Border.all(color: cs.onSurface, width: 2) : null),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(width: 10),
                  Icon(Icons.tune_rounded, color: cs.primary),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _tile(cs, icon: Icons.public_rounded, title: 'Регион (${themeCtrl.regionCode})', subtitle: themeCtrl.regionName, onTap: () => showRegionPickerSheet(context, () => setState(() {}))),
              const SizedBox(width: 10),
              _tile(cs, icon: Icons.notifications_active_rounded, title: 'Звонки', subtitle: 'Время уроков', onTap: () { Navigator.pop(context); widget.onOpenBells(); }),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _tile(cs, icon: Icons.lock_rounded, title: 'Защита входа', subtitle: 'Изменить PIN-код', onTap: () { Navigator.pop(context); Navigator.push(context, MaterialPageRoute(builder: (_) => const PinScreen(isSetup: true))); }),
              const SizedBox(width: 10),
              _tile(cs, icon: Icons.share_rounded, title: 'Сводка', subtitle: 'Скопировать баллы', onTap: () { final report = 'YouSchool • Средний балл: $totalAvg, Пятёрок: $fivesCount, Выполнено ДЗ: ${widget.doneHwCount}'; Clipboard.setData(ClipboardData(text: report)); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Сводка успеваемости скопирована'))); }),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 48), backgroundColor: cs.errorContainer, foregroundColor: cs.onErrorContainer, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18))),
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
            label: const Text('Выйти из аккаунта'),
          ),
        ],
      ),
    );
  }
}
