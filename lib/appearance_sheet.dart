import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'main.dart';

class AppearanceSheet extends StatefulWidget {
  final VoidCallback onStartMorphDemo;
  const AppearanceSheet({super.key, required this.onStartMorphDemo});

  @override
  State<AppearanceSheet> createState() => _AppearanceSheetState();
}

class _AppearanceSheetState extends State<AppearanceSheet> {
  double _hue = 220;

  @override
  void initState() {
    super.initState();
    _hue = HSVColor.fromColor(themeCtrl.seed).hue;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = themeCtrl.mode == ThemeMode.dark;
    final presets = [
      (const Color(0xFF3B5BA9), 'Индиго'),
      (const Color(0xFF2D6A4F), 'Изумруд'),
      (const Color(0xFF6B4FA8), 'Аметист'),
      (const Color(0xFF9C4138), 'Терракот'),
      (const Color(0xFF006874), 'Бирюза'),
      (const Color(0xFF8C5000), 'Янтарь'),
      (const Color(0xFFAD1457), 'Рубин'),
      (const Color(0xFF2E7D32), 'Хвоя'),
    ];
    final fonts = [
      ('Default', 'Стандарт'),
      ('serif', 'Книжный'),
      ('monospace', 'Код / Моно'),
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Управление оформлением', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w900)),
          const SizedBox(height: 14),

          // 1. Темы и свои цвета
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: cs.surfaceContainerHighest.withOpacity(0.5), borderRadius: BorderRadius.circular(24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Темы и палитра цветов', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 46,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: presets.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 8),
                    itemBuilder: (_, idx) {
                      final item = presets[idx];
                      final sel = themeCtrl.seed.value == item.$1.value;
                      return GestureDetector(
                        onTapDown: (d) {
                          HapticFeedback.selectionClick();
                          _hue = HSVColor.fromColor(item.$1).hue;
                          themeCtrl.setSeed(item.$1, d.globalPosition);
                          setState(() {});
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 240),
                          width: sel ? 86 : 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: item.$1,
                            borderRadius: BorderRadius.circular(22),
                            border: sel ? Border.all(color: cs.onSurface, width: 2.5) : null,
                          ),
                          child: Center(
                            child: sel ? Text(item.$2, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11.5)) : const SizedBox.shrink(),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Text('Свой оттенок цвета (${_hue.round()}°):', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                Slider(
                  value: _hue,
                  min: 0,
                  max: 360,
                  activeColor: HSVColor.fromAHSV(1, _hue, 0.75, 0.85).toColor(),
                  onChanged: (v) {
                    setState(() => _hue = v);
                    final c = HSVColor.fromAHSV(1, v, 0.72, 0.82).toColor();
                    themeCtrl.setSeed(c, Offset(MediaQuery.of(context).size.width / 2, 260));
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Тёмная тема', style: TextStyle(fontWeight: FontWeight.w600)),
                  secondary: Icon(isDark ? Icons.dark_mode_rounded : Icons.light_mode_rounded),
                  value: isDark,
                  onChanged: (_) {
                    themeCtrl.toggleTheme(Offset(MediaQuery.of(context).size.width / 2, 120));
                    setState(() {});
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 2. Шрифт и масштаб текста
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: cs.surfaceContainerHighest.withOpacity(0.5), borderRadius: BorderRadius.circular(24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Шрифт и размер текста', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                const SizedBox(height: 10),
                Row(
                  children: fonts.map((f) {
                    final sel = themeCtrl.fontFamily == f.$1;
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 3),
                        child: ChoiceChip(
                          label: Text(f.$2, style: TextStyle(fontFamily: f.$1 == 'Default' ? null : f.$1, fontSize: 12)),
                          selected: sel,
                          onSelected: (_) async {
                            await themeCtrl.setFont(f.$1, themeCtrl.fontScale);
                            setState(() {});
                          },
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 8),
                Text('Масштаб шрифта: ${(themeCtrl.fontScale * 100).round()}%', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                Slider(
                  value: themeCtrl.fontScale,
                  min: 0.90,
                  max: 1.15,
                  divisions: 5,
                  onChanged: (v) async {
                    await themeCtrl.setFont(themeCtrl.fontFamily, double.parse(v.toStringAsFixed(2)));
                    setState(() {});
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // 3. Компоновка и расположение элементов
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: cs.surfaceContainerHighest.withOpacity(0.5), borderRadius: BorderRadius.circular(24)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Расположение элементов (Интерфейс)', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Перенести пилюлю меню наверх', style: TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: const Text('Вместо нижней панели навигации'),
                  value: themeCtrl.navOnTop,
                  onChanged: (v) async {
                    await themeCtrl.setBoolPref('pref_nav_top', v);
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Показывать новости СМИ на Главной', style: TextStyle(fontWeight: FontWeight.w600)),
                  value: themeCtrl.showNewsOnHome,
                  onChanged: (v) async {
                    await themeCtrl.setBoolPref('pref_show_news', v);
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Размытие фона карточек (Blur)', style: TextStyle(fontWeight: FontWeight.w600)),
                  value: themeCtrl.glassBlur,
                  onChanged: (v) async {
                    await themeCtrl.setBoolPref('pref_glass_blur', v);
                    setState(() {});
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Тактильная вибрация (Haptics)', style: TextStyle(fontWeight: FontWeight.w600)),
                  value: themeCtrl.hapticsEnabled,
                  onChanged: (v) async {
                    await themeCtrl.setBoolPref('pref_haptics', v);
                    setState(() {});
                  },
                ),
                const SizedBox(height: 6),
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
          ),
        ],
      ),
    );
  }
}
