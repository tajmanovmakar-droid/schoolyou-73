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

class _SettingsSheetState extends State<SettingsSheet> {
  late bool _god;
  String _channelUrl = 'https://t.me';

  @override
  void initState() {
    super.initState();
    _god = widget.godMode;
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _channelUrl = p.getString('pref_channel_url') ?? 'https://t.me');
    });
  }

  Future<void> _openExternal(String url) async {
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  void _editChannelLink() {
    final ctrl = TextEditingController(text: _channelUrl);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Ссылка на Telegram-канал'),
        content: TextField(controller: ctrl, decoration: const InputDecoration(hintText: 'https://t.me')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Отмена')),
          FilledButton(
            onPressed: () async {
              var u = ctrl.text.trim();
              if (u.isNotEmpty && !u.startsWith('http')) u = 'https://$u';
              final p = await SharedPreferences.getInstance();
              await p.setString('pref_channel_url', u);
              if (mounted) setState(() => _channelUrl = u);
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  Widget _quickPill(ColorScheme cs, {required IconData icon, required String label, required bool active, required String info, required VoidCallback onTap}) {
    final bg = active ? const Color(0xFF1D1F24) : cs.surfaceContainerHighest.withOpacity(0.65);
    final fg = active ? Colors.white : cs.onSurface;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          if (themeCtrl.hapticsEnabled) HapticFeedback.selectionClick();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 240),
          height: 52,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(18)),
          child: Row(
            children: [
              Icon(icon, size: 19, color: fg),
              const SizedBox(width: 8),
              Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: fg))),
              GestureDetector(
                onTap: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(info), duration: const Duration(seconds: 2))),
                child: Icon(Icons.info_rounded, size: 18, color: fg.withOpacity(0.55)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gridTile(ColorScheme cs, {required String title, required IconData icon, required Color accent, required VoidCallback onTap}) {
    return Expanded(
      child: BouncyPress(
        onTap: onTap,
        child: Container(
          height: 102,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: cs.surfaceContainerHighest.withOpacity(0.55), borderRadius: BorderRadius.circular(22)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Align(alignment: Alignment.topRight, child: Icon(icon, size: 28, color: accent)),
              Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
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
    final dots = [const Color(0xFF1D1F24), const Color(0xFF3B5BA9), const Color(0xFF2D6A4F), const Color(0xFFAD1457)];

    final graded = widget.grades.where((g) => g.items.isNotEmpty).toList();
    final totalAvg = _god ? '5.00' : (graded.isEmpty ? '—' : (graded.map((g) => g.average).reduce((a, b) => a + b) / graded.length).toStringAsFixed(2));
    final fivesCount = _god
        ? widget.grades.fold<int>(0, (s, g) => s + (g.items.isEmpty ? 2 : g.items.length))
        : widget.grades.fold<int>(0, (s, g) => s + g.items.where((m) => m.value == 5).length);

    final repoUrl = ['https:', '', 'github.com', 'tajmanovmakar-droid', 'schoolyou-73'].join('/');

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            decoration: BoxDecoration(color: const Color(0xFF1A1C1E), borderRadius: BorderRadius.circular(30)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white12,
                      child: IconButton(padding: EdgeInsets.zero, icon: const Icon(Icons.arrow_back_rounded, color: Colors.white, size: 19), onPressed: () => Navigator.pop(context)),
                    ),
                    const SizedBox(width: 10),
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: cs.primaryContainer,
                      child: Text(widget.studentName.isNotEmpty ? widget.studentName[0] : 'У', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: cs.onPrimaryContainer)),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(widget.studentName, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 15)),
                    ),
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: Colors.white12,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        icon: Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded, color: Colors.white, size: 18),
                        onPressed: () {
                          themeCtrl.toggleTheme(Offset(MediaQuery.of(context).size.width / 2, 120));
                          setState(() {});
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                const Row(
                  children: [
                    Icon(Icons.menu_book_rounded, color: Colors.white, size: 34),
                    SizedBox(width: 10),
                    Text('YouSchool', style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.w900, letterSpacing: -0.8)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onLongPress: _editChannelLink,
                        onTap: () => _openExternal(_channelUrl),
                        child: Container(
                          height: 62,
                          decoration: BoxDecoration(color: const Color(0xFF1982D8), borderRadius: BorderRadius.circular(18)),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.send_rounded, color: Colors.white, size: 22),
                              SizedBox(height: 3),
                              Text('Канал', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => _openExternal(repoUrl),
                        child: Container(
                          height: 62,
                          decoration: BoxDecoration(color: const Color(0xFFEF6C00), borderRadius: BorderRadius.circular(18)),
                          child: const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.account_tree_rounded, color: Colors.white, size: 22),
                              SizedBox(height: 3),
                              Text('Исходники', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
                            ],
                          ),
                        ),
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
              _quickPill(
                cs,
                icon: Icons.auto_awesome_rounded,
                label: 'Режим 5.00',
                active: _god,
                info: 'Режим отличника: превращает все оценки в пятёрки',
                onTap: () async {
                  final next = !_god;
                  setState(() => _god = next);
                  widget.onGodModeChanged(next);
                  final p = await SharedPreferences.getInstance();
                  await p.setBool('pref_god_mode', next);
                },
              ),
              const SizedBox(width: 8),
              _quickPill(
                cs,
                icon: Icons.ac_unit_rounded,
                label: 'Снег ❄️',
                active: themeCtrl.shakeSnow,
                info: 'Потряси телефон — по экрану пойдёт снег',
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
              _quickPill(
                cs,
                icon: Icons.blur_on_rounded,
                label: 'Обои Pixel',
                active: themeCtrl.liveWallpaper,
                info: 'Анимированные размытые фигуры Material You на фоне',
                onTap: () async {
                  await themeCtrl.setBoolPref('pref_live_wallpaper', !themeCtrl.liveWallpaper);
                  setState(() {});
                },
              ),
              const SizedBox(width: 8),
              _quickPill(
                cs,
                icon: Icons.lens_blur_rounded,
                label: 'Блюр фона',
                active: themeCtrl.glassBlur,
                info: 'Размытие заднего плана при открытии карточек',
                onTap: () async {
                  await themeCtrl.setBoolPref('pref_glass_blur', !themeCtrl.glassBlur);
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
              decoration: BoxDecoration(color: cs.surfaceContainerHighest.withOpacity(0.55), borderRadius: BorderRadius.circular(24)),
              child: Column(
                children: [
                  Row(
                    children: [
                      const Expanded(child: Text('Оформление', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800))),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text('Aa', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 4),
                          Row(
                            children: dots.map((c) {
                              return GestureDetector(
                                onTapDown: (d) {
                                  themeCtrl.setSeed(c, d.globalPosition);
                                  setState(() {});
                                },
                                child: Container(
                                  width: 15,
                                  height: 15,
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
                        ],
                      ),
                      const SizedBox(width: 12),
                      CircleAvatar(
                        radius: 22,
                        backgroundColor: cs.surfaceContainerHigh,
                        child: const Icon(Icons.settings_rounded, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    height: 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: const Color(0xFF1D1F24), borderRadius: BorderRadius.circular(14)),
                    child: const Text('MD3', style: TextStyle(fontWeight: FontWeight.w800, color: Colors.white, letterSpacing: 0.5)),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _gridTile(
                cs,
                title: 'Регион (${themeCtrl.regionCode})',
                icon: Icons.public_rounded,
                accent: cs.primary,
                onTap: () => showRegionPickerSheet(context, () => setState(() {})),
              ),
              const SizedBox(width: 10),
              _gridTile(
                cs,
                title: 'Успехи 📜',
                icon: Icons.history_edu_rounded,
                accent: const Color(0xFFEF6C00),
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
              _gridTile(
                cs,
                title: 'Защита входа',
                icon: Icons.lock_rounded,
                accent: cs.onSurface,
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const PinScreen(isSetup: true)));
                },
              ),
              const SizedBox(width: 10),
              _gridTile(
                cs,
                title: 'Звонки',
                icon: Icons.notifications_rounded,
                accent: cs.onSurface,
                onTap: () {
                  Navigator.pop(context);
                  widget.onOpenBells();
                },
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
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
            label: const Text('Выйти из аккаунта'),
          ),
        ],
      ),
    );
  }
}
