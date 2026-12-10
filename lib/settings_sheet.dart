import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'main.dart';
import 'auth_screens.dart';
import 'pin_screen.dart';
import 'sgo_api.dart';
import 'scroll_roulette.dart';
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

class _SettingsSheetState extends State<SettingsSheet> with SingleTickerProviderStateMixin {
  late bool _god;
  int _iconTick = 0;
  late final AnimationController _spinCtrl;

  @override
  void initState() {
    super.initState();
    _god = widget.godMode;
    _spinCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 16))..repeat();
  }

  @override
  void dispose() {
    _spinCtrl.dispose();
    super.dispose();
  }

  Future<void> _openExternal(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Widget _modeCapsule(ColorScheme cs, {required IconData icon, required String title, required String sub, required bool active, required VoidCallback onTap}) {
    final bg = active ? cs.primaryContainer : cs.surfaceContainerLow;
    final fg = active ? cs.onPrimaryContainer : cs.onSurface;
    return Expanded(
      child: BouncyPress(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutBack,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: active ? cs.primary.withOpacity(0.5) : cs.outlineVariant.withOpacity(0.25)),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 16,
                backgroundColor: active ? cs.primary : cs.surfaceContainerHighest,
                child: AnimatedActionIcon(icon: icon, size: 17, color: active ? cs.onPrimary : cs.onSurfaceVariant, trigger: active ? 1 : 0, motion: 'spin'),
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

  Widget _actionCard(ColorScheme cs, {required String title, required String subtitle, required IconData icon, required Color tint, required VoidCallback onTap}) {
    return Expanded(
      child: BouncyPress(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: cs.outlineVariant.withOpacity(0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: tint.withOpacity(0.16), borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: tint, size: 22),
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
    final totalAvg = _god ? '5.00' : (graded.isEmpty ? '—' : (graded.map((g) => g.average).reduce((a, b) => a + b) / graded.length).toStringAsFixed(2));
    final fivesCount = _god
        ? widget.grades.fold<int>(0, (s, g) => s + (g.items.isEmpty ? 2 : g.items.length))
        : widget.grades.fold<int>(0, (s, g) => s + g.items.where((m) => m.value == 5).length);

    final tgUrl = ['https:', '', 't.me', 'YouSchoolMD3'].join('/');
    final repoUrl = ['https:', '', 'github.com', 'tajmanovmakar-droid', 'schoolyou-73'].join('/');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 2, 18, 32),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [cs.primaryContainer, cs.secondaryContainer],
              ),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 22,
                      backgroundColor: cs.primary,
                      child: Text(widget.studentName.isNotEmpty ? widget.studentName[0] : 'У',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: cs.onPrimary)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.studentName, maxLines: 1, overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: cs.onPrimaryContainer)),
                          Text('Балл: $totalAvg • Пятёрок: $fivesCount • Регион ${themeCtrl.regionCode}',
                              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: cs.onPrimaryContainer.withOpacity(0.8))),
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
                const SizedBox(height: 16),
                Row(
                  children: [
                    AnimatedBuilder(
                      animation: _spinCtrl,
                      builder: (_, child) => Transform.rotate(angle: _spinCtrl.value * 2 * pi, child: child),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(color: cs.primary, borderRadius: BorderRadius.circular(16)),
                        child: Icon(Icons.menu_book_rounded, color: cs.onPrimary, size: 24),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('YouSchool', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.0, color: cs.onPrimaryContainer)),
                        Text('Material Design 3 Expressive', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: cs.onPrimaryContainer.withOpacity(0.75))),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          backgroundColor: const Color(0xFF1982D8),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                        onPressed: () async { setState(() => _iconTick++); await Future.delayed(const Duration(milliseconds: 260)); _openExternal(tgUrl); },
                        icon: AnimatedActionIcon(icon: Icons.send_rounded, color: Colors.white, size: 18, trigger: _iconTick, motion: 'fly'),
                        label: const Text('Канал TG', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          backgroundColor: const Color(0xFFEF6C00),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                        ),
                        onPressed: () async { setState(() => _iconTick++); await Future.delayed(const Duration(milliseconds: 240)); _openExternal(repoUrl); },
                        icon: AnimatedActionIcon(icon: Icons.code_rounded, color: Colors.white, size: 18, trigger: _iconTick, motion: 'spin'),
                        label: const Text('Исходники', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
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
              _modeCapsule(
                cs,
                icon: Icons.auto_awesome_rounded,
                title: 'Режим 5.00',
                sub: _god ? 'Включён' : 'Выкл',
                active: _god,
                onTap: () async {
                  final next = !_god;
                  setState(() => _god = next);
                  widget.onGodModeChanged(next);
                  final p = await SharedPreferences.getInstance();
                  await p.setBool('pref_god_mode', next);
                },
              ),
              const SizedBox(width: 8),
              _modeCapsule(
                cs,
                icon: Icons.ac_unit_rounded,
                title: 'Снег ❄️',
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
              _modeCapsule(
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
              _modeCapsule(
                cs,
                icon: Icons.battery_saver_rounded,
                title: 'Эко-режим',
                sub: themeCtrl.batterySaver ? 'Без лишних FX' : 'Выкл',
                active: themeCtrl.batterySaver,
                onTap: () async {
                  await themeCtrl.setBoolPref('pref_battery_saver', !themeCtrl.batterySaver);
                  setState(() {});
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          BouncyPress(
            onTap: () => showPixelSheet(
              context: context,
              builder: (_) => AppearanceSheet(onStartMorphDemo: widget.onStartMorphDemo),
            ),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: cs.outlineVariant.withOpacity(0.28)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Оформление MD3', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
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
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: themeCtrl.seed.value == c.value ? Border.all(color: cs.onSurface, width: 2) : null,
                          ),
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
              _actionCard(
                cs,
                title: 'Регион (${themeCtrl.regionCode})',
                subtitle: themeCtrl.regionName,
                icon: Icons.public_rounded,
                tint: cs.primary,
                onTap: () => showRegionPickerSheet(context, () => setState(() {})),
              ),
              const SizedBox(width: 10),
              _actionCard(
                cs,
                title: 'Успехи 📜',
                subtitle: 'Рулетка грамот',
                icon: Icons.history_edu_rounded,
                tint: const Color(0xFFEF6C00),
                onTap: () => showPixelSheet(
                  context: context,
                  builder: (_) => HistoricalReportRoulette(totalAvg: totalAvg, fivesCount: fivesCount, doneHw: widget.doneHwCount),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _actionCard(
                cs,
                title: 'Защита входа',
                subtitle: 'Изменить PIN-код',
                icon: Icons.lock_rounded,
                tint: cs.tertiary,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const PinScreen(isSetup: true)));
                },
              ),
              const SizedBox(width: 10),
              _actionCard(
                cs,
                title: 'Звонки',
                subtitle: 'Время уроков',
                icon: Icons.notifications_active_rounded,
                tint: cs.secondary,
                onTap: () {
                  Navigator.pop(context);
                  widget.onOpenBells();
                },
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              backgroundColor: cs.errorContainer,
              foregroundColor: cs.onErrorContainer,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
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
            label: const Text('Выйти из аккаунта'),
          ),
        ],
      ),
    );
  }
}
