import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'sgo_api.dart';

class LessonDetailScreen extends StatefulWidget {
  final LessonItem lesson;
  final String dayTitle;
  final String initialNote;
  final bool isDone;
  final bool godMode;
  final VoidCallback onToggleDone;
  final ValueChanged<String> onSaveNote;

  const LessonDetailScreen({
    super.key,
    required this.lesson,
    required this.dayTitle,
    required this.initialNote,
    required this.isDone,
    required this.godMode,
    required this.onToggleDone,
    required this.onSaveNote,
  });

  @override
  State<LessonDetailScreen> createState() => _LessonDetailScreenState();
}

class _LessonDetailScreenState extends State<LessonDetailScreen> {
  late TextEditingController _noteCtrl;
  late bool _done;

  @override
  void initState() {
    super.initState();
    _noteCtrl = TextEditingController(text: widget.initialNote);
    _done = widget.isDone;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l = widget.lesson;
    final isLink = l.homework.contains('http');
    final markVal = widget.godMode && l.mark.isNotEmpty ? '5' : l.mark;
    final markReason = widget.godMode && l.mark.isNotEmpty
        ? 'ответ на уроке'
        : (l.markDetail?.reason ?? 'ответ на уроке');
    final isBad = markVal == '2' || markVal == '3';

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Урок ${l.num}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            Text(widget.dayTitle, style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () {
              HapticFeedback.mediumImpact();
              setState(() => _done = !_done);
              widget.onToggleDone();
            },
            icon: Icon(
              _done ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
              color: _done ? cs.primary : cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 36),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(26)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: cs.primaryContainer,
                      child: Text('${l.num}', style: TextStyle(fontWeight: FontWeight.bold, color: cs.onPrimaryContainer)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(child: Text(l.subject, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800))),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(height: 1, color: cs.outlineVariant.withOpacity(0.4)),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(l.time, style: TextStyle(fontWeight: FontWeight.w600, color: cs.onSurfaceVariant)),
                    if (l.room.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: cs.secondaryContainer, borderRadius: BorderRadius.circular(12)),
                        child: Text('Каб. ${l.room}', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: cs.onSecondaryContainer)),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (l.teacher.isNotEmpty || l.topic.isNotEmpty) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (l.teacher.isNotEmpty)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(22)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Учитель', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                          const SizedBox(height: 4),
                          Text(l.teacher, style: TextStyle(fontWeight: FontWeight.w700, color: cs.primary, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
                if (l.teacher.isNotEmpty && l.topic.isNotEmpty) const SizedBox(width: 10),
                if (l.topic.isNotEmpty)
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(22)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Тема урока', style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant)),
                          const SizedBox(height: 4),
                          Text(l.topic, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
          ],
          Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(24)),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 6, color: cs.tertiary),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.home_work_rounded, size: 18, color: cs.tertiary),
                              const SizedBox(width: 8),
                              Text('Домашнее задание', style: TextStyle(fontWeight: FontWeight.bold, color: cs.tertiary)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(l.homework, style: const TextStyle(fontSize: 16, height: 1.45)),
                          if (isLink) ...[
                            const SizedBox(height: 14),
                            FilledButton.tonalIcon(
                              onPressed: () {
                                Clipboard.setData(ClipboardData(text: l.homework));
                                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Ссылка ЦОК скопирована!')));
                              },
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: const Text('Скопировать ссылку'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (markVal.isNotEmpty) ...[
            const SizedBox(height: 28),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.5, end: 1.0),
              duration: const Duration(milliseconds: 600),
              curve: Curves.elasticOut,
              builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
              child: Column(
                children: [
                  Text(
                    markReason.toLowerCase(),
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: isBad ? cs.error : cs.onSurface),
                  ),
                  const SizedBox(height: 6),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      if (isBad)
                        Text(
                          markVal,
                          style: TextStyle(
                            fontSize: 64,
                            fontWeight: FontWeight.w900,
                            foreground: Paint()
                              ..style = PaintingStyle.stroke
                              ..strokeWidth = 6
                              ..color = cs.error,
                          ),
                        ),
                      Text(
                        markVal,
                        style: TextStyle(fontSize: 64, fontWeight: FontWeight.w900, color: isBad ? Colors.white : cs.onSurface),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 28),
          TextField(
            controller: _noteCtrl,
            decoration: InputDecoration(
              labelText: 'Личная заметка к уроку',
              prefixIcon: const Icon(Icons.edit_note_rounded),
              filled: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
            ),
            onSubmitted: (val) => widget.onSaveNote(val),
          ),
          const SizedBox(height: 10),
          FilledButton.tonal(
            style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 48)),
            onPressed: () {
              widget.onSaveNote(_noteCtrl.text);
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Заметка сохранена')));
            },
            child: const Text('Сохранить заметку'),
          ),
        ],
      ),
    );
  }
}
