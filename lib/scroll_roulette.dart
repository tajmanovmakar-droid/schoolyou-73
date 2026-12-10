import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'main.dart';

class HistoricalReportRoulette extends StatefulWidget {
  final String totalAvg;
  final int fivesCount;
  final int doneHw;
  const HistoricalReportRoulette({
    super.key,
    required this.totalAvg,
    required this.fivesCount,
    required this.doneHw,
  });

  @override
  State<HistoricalReportRoulette> createState() => _HistoricalReportRouletteState();
}

class _HistoricalReportRouletteState extends State<HistoricalReportRoulette> {
  final FixedExtentScrollController _wheelCtrl = FixedExtentScrollController(initialItem: 0);
  int _selected = 0;
  bool _spinning = false;

  List<(String, String)> _buildStyles() {
    final avgNum = double.tryParse(widget.totalAvg) ?? 4.0;
    final good = avgNum >= 4.2;
    final a = widget.totalAvg;
    final f = widget.fivesCount;
    final hw = widget.doneHw;

    return [
      (
        '📜 Царская грамота',
        good
            ? 'Бью челом, государь! Спешу донести до светлых очей Ваших, что в сем триместре в грамоте моей ученической числится средний балл $a, а пятёрок полновесных стяжал я $f штук. Слово моё твёрдо!'
            : 'Бью челом, государь! Враги коварные и задачи хитрые одолевали в сем триместре, посему средний балл вышел $a, но $f пятёрок я всё же добыл и духом не пал!'
      ),
      (
        '🎩 Светский XIX век',
        good
            ? 'Милостивый государь! Позвольте засвидетельствовать моё глубочайшее почтение и уведомить Вас, что на поприще наук я достиг балла $a, заслужив $f высших похвал. Честь имею!'
            : 'Милостивый государь! Смею доложить, что сей триместр выдался весьма бурным: мой текущий балл составляет $a, однако смею заверить, что к финалу положение будет блестяще исправлено!'
      ),
      (
        '⚔️ Рыцарский указ',
        good
            ? 'Слушайте все, кто в замке! Умом и усердием одолел я все испытания триместра, удержав средний балл $a и добыв $f золотых пятёрок. Да будет так!'
            : 'Слушайте все, кто в замке! Битва с науками была жестокой, щит мой трещал под натиском контрольных (балл $a), но $f трофейных пятёрок я унёс с поля боя!'
      ),
      (
        '💰 Купеческое слово',
        good
            ? 'Почтеннейший! Докладываю без утайки: дело идёт исправно — средний балл вытянул на $a, да пятёрок в сундук сложил ровно $f. Слово купеческое!'
            : 'Почтеннейший! Нынче на рынке знаний спрос строгий — балл держится на отметке $a, зато в сундуке уже звенит $f пятёрок, а к концу триместра ещё доберём!'
      ),
      (
        '🚩 Советский рапорт',
        'Товарищ! Рапортую о ходе выполнения учебного плана: средний балл составляет $a, получено $f отличных оценок, выполнено $hw домашних заданий!'
      ),
    ];
  }

  Future<void> _spinRoulette() async {
    if (_spinning) return;
    setState(() => _spinning = true);
    final styles = _buildStyles();
    final rnd = Random();
    final extraRounds = 2 + rnd.nextInt(2);
    final nextIdx = (_selected + 1 + rnd.nextInt(styles.length - 1)) % styles.length;
    final targetItem = _wheelCtrl.selectedItem + extraRounds * styles.length + ((nextIdx - _selected + styles.length) % styles.length);

    await _wheelCtrl.animateToItem(
      targetItem,
      duration: const Duration(milliseconds: 1400),
      curve: Curves.easeOutCubic,
    );
    if (mounted) {
      setState(() {
        _selected = nextIdx;
        _spinning = false;
      });
    }
  }

  @override
  void dispose() {
    _wheelCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final styles = _buildStyles();
    final current = styles[_selected % styles.length];

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 4, 22, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Рулетка исторических грамот', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          Container(
            height: 112,
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withOpacity(0.55),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 38,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: cs.secondaryContainer, borderRadius: BorderRadius.circular(14)),
                ),
                ListWheelScrollView.useDelegate(
                  controller: _wheelCtrl,
                  itemExtent: 38,
                  perspective: 0.004,
                  diameterRatio: 1.5,
                  physics: const FixedExtentScrollPhysics(),
                  onSelectedItemChanged: (idx) {
                    if (themeCtrl.hapticsEnabled) HapticFeedback.selectionClick();
                    setState(() => _selected = idx % styles.length);
                  },
                  childDelegate: ListWheelChildLoopingListDelegate(
                    children: List.generate(styles.length, (i) {
                      final active = i == (_selected % styles.length);
                      return Center(
                        child: Text(
                          styles[i].$1,
                          style: TextStyle(
                            fontSize: active ? 16 : 14,
                            fontWeight: active ? FontWeight.w800 : FontWeight.w500,
                            color: active ? cs.onSecondaryContainer : cs.onSurfaceVariant,
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: cs.tertiaryContainer.withOpacity(0.65), borderRadius: BorderRadius.circular(24)),
            child: Text('«${current.$2}»', style: TextStyle(fontSize: 15, height: 1.42, fontWeight: FontWeight.w600, color: cs.onTertiaryContainer)),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                  onPressed: _spinRoulette,
                  icon: const Icon(Icons.casino_rounded),
                  label: Text(_spinning ? 'Крутится...' : 'Крутить'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: current.$2));
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Грамота скопирована!')));
                  },
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('Скопировать'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
