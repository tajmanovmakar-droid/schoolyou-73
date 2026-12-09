import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'sgo_api.dart';

class CalendarScreen extends StatefulWidget {
  final List<DaySchedule> loadedDays;
  final ValueChanged<int>? onSelectDayIndex;
  const CalendarScreen({super.key, required this.loadedDays, this.onSelectDayIndex});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month, 1);
  DateTime _selectedDate = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);

  String? _holidayReason(DateTime d) {
    if (d.weekday == DateTime.sunday) return 'Выходной день • Воскресенье';
    if (d.month == 11 && d.day >= 1 && d.day <= 8) return 'Осенние каникулы';
    if (d.month == 11 && d.day == 4) return 'День народного единства';
    if (d.month == 12 && d.day >= 29) return 'Зимние каникулы';
    if (d.month == 1 && d.day <= 11) return 'Новогодние праздники и зимние каникулы';
    if (d.month == 2 && d.day == 23) return 'День защитника Отечества';
    if (d.month == 3 && d.day == 8) return 'Международный женский день';
    if (d.month == 3 && d.day >= 22 && d.day <= 29) return 'Весенние каникулы';
    if (d.month == 5 && (d.day == 1 || d.day == 9)) return 'Государственный праздник';
    return null;
  }

  int _findScheduleIndex(DateTime d) {
    final iso = '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    for (int i = 0; i < widget.loadedDays.length; i++) {
      if (widget.loadedDays[i].dateIso.startsWith(iso)) return i;
    }
    return -1;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    const months = ['', 'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь', 'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь'];
    const weekHeaders = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

    final firstDay = DateTime(_focusedMonth.year, _focusedMonth.month, 1);
    final daysInMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 0).day;
    final leadingBlanks = firstDay.weekday - 1;

    final reason = _holidayReason(_selectedDate);
    final schedIdx = _findScheduleIndex(_selectedDate);
    final schedule = schedIdx >= 0 ? widget.loadedDays[schedIdx] : null;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
      children: [
        Builder(builder: (_) {
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          final winterBreak = DateTime(now.year, 12, 29);
          final daysLeft = winterBreak.difference(today).inDays;
          final label = daysLeft > 0
              ? 'До Новогодних каникул: \$daysLeft дн.'
              : 'Ура! Идут Новогодние каникулы 🎉';
          final prog = (1.0 - (daysLeft.clamp(0, 45) / 45.0)).clamp(0.05, 1.0);
          return Container(
            margin: const EdgeInsets.only(bottom: 14),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: cs.tertiaryContainer, borderRadius: BorderRadius.circular(24)),
            child: Row(
              children: [
                SizedBox(
                  width: 44,
                  height: 44,
                  child: CircularProgressIndicator(
                    value: prog,
                    strokeWidth: 5,
                    backgroundColor: cs.onTertiaryContainer.withOpacity(0.15),
                    color: cs.onTertiaryContainer,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: cs.onTertiaryContainer)),
                      Text('Каникулы с 29 декабря по 11 января', style: TextStyle(fontSize: 12, color: cs.onTertiaryContainer.withOpacity(0.8))),
                    ],
                  ),
                ),
              ],
            ),
          );
        }),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(28)),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton.filledTonal(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1, 1));
                    },
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Text('${months[_focusedMonth.month]} ${_focusedMonth.year}', style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                  IconButton.filledTonal(
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      setState(() => _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1, 1));
                    },
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  for (final w in weekHeaders)
                    Expanded(child: Center(child: Text(w, style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: cs.onSurfaceVariant)))),
                ],
              ),
              const SizedBox(height: 8),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: leadingBlanks + daysInMonth,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 6, crossAxisSpacing: 6),
                itemBuilder: (_, idx) {
                  if (idx < leadingBlanks) return const SizedBox();
                  final dayNum = idx - leadingBlanks + 1;
                  final date = DateTime(_focusedMonth.year, _focusedMonth.month, dayNum);
                  final isSel = date.year == _selectedDate.year && date.month == _selectedDate.month && date.day == _selectedDate.day;
                  final isHoliday = _holidayReason(date) != null;
                  final dayIdx = _findScheduleIndex(date);
                  final hasLessons = dayIdx >= 0 && widget.loadedDays[dayIdx].lessons.isNotEmpty;

                  Color bg = Colors.transparent;
                  Color fg = cs.onSurface;
                  if (isSel) {
                    bg = cs.primary;
                    fg = cs.onPrimary;
                  } else if (isHoliday) {
                    bg = cs.errorContainer.withOpacity(0.65);
                    fg = cs.onErrorContainer;
                  } else if (hasLessons) {
                    bg = cs.secondaryContainer.withOpacity(0.5);
                    fg = cs.onSecondaryContainer;
                  }

                  return GestureDetector(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      setState(() => _selectedDate = date);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
                      child: Center(child: Text('$dayNum', style: TextStyle(fontWeight: isSel || isHoliday ? FontWeight.bold : FontWeight.w500, color: fg))),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(color: reason != null ? cs.errorContainer : cs.primaryContainer, borderRadius: BorderRadius.circular(26)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_selectedDate.day} ${months[_selectedDate.month]} • ${weekHeaders[_selectedDate.weekday - 1]}',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: reason != null ? cs.onErrorContainer : cs.onPrimaryContainer),
              ),
              const SizedBox(height: 6),
              Text(
                reason ?? (schedule != null && schedule.lessons.isNotEmpty ? 'Учебный день (${schedule.lessons.length} ур.)' : 'Учебный день'),
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: reason != null ? cs.onErrorContainer : cs.onPrimaryContainer),
              ),
              if (schedIdx >= 0 && widget.onSelectDayIndex != null) ...[
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    HapticFeedback.mediumImpact();
                    widget.onSelectDayIndex!(schedIdx);
                  },
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Открыть этот день в Дневнике'),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
