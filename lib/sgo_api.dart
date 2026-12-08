import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class MarkDetail {
  final String value;
  final String reason;
  final int weight;
  MarkDetail({required this.value, required this.reason, this.weight = 10});
}

class LessonItem {
  final int num;
  final String subject;
  final String time;
  final String startTime;
  final String endTime;
  final String room;
  final String teacher;
  final String topic;
  final String homework;
  final MarkDetail? markDetail;
  final bool isWindow;

  LessonItem({
    required this.num,
    required this.subject,
    required this.time,
    this.startTime = '',
    this.endTime = '',
    this.room = '',
    this.teacher = '',
    this.topic = '',
    this.homework = '',
    this.markDetail,
    this.isWindow = false,
  });

  String get mark => markDetail?.value ?? '';
  String get uid => '${subject}_$num';
}

class DaySchedule {
  final String label;
  final String dateIso;
  final List<LessonItem> lessons;
  DaySchedule({required this.label, required this.dateIso, required this.lessons});
}

class WeightedMark {
  final int value;
  final int weight;
  final String date;
  WeightedMark({required this.value, required this.weight, required this.date});
}

class SubjectGrades {
  final String subject;
  final List<WeightedMark> items;
  SubjectGrades({required this.subject, required this.items});

  List<int> get marks => items.map((e) => e.value).toList();

  double get average {
    if (items.isEmpty) return 0.0;
    int weightedSum = 0;
    int totalWeight = 0;
    for (final m in items) {
      weightedSum += m.value * m.weight;
      totalWeight += m.weight;
    }
    return totalWeight == 0 ? 0.0 : weightedSum / totalWeight;
  }

  int fivesNeededFor(double target) {
    if (items.isEmpty || average >= target) return 0;
    int wSum = items.fold(0, (s, m) => s + m.value * m.weight);
    int wTot = items.fold(0, (s, m) => s + m.weight);
    int added = 0;
    while ((wSum / wTot) < target && added < 30) {
      wSum += 5 * 10;
      wTot += 10;
      added += 1;
    }
    return added;
  }
}

class DiaryPayload {
  final String studentName;
  final List<DaySchedule> days;
  final int todayIndex;
  final List<SubjectGrades> subjectGrades;
  DiaryPayload({required this.studentName, required this.days, required this.todayIndex, required this.subjectGrades});
}

class SgoApi {
  static String rawDiaryJson = '';
  static String studentNameCache = 'Ученик';

  static Future<void> saveSessionData(String name, String bigJson) async {
    studentNameCache = name;
    rawDiaryJson = bigJson;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('student_name', name);
    await prefs.setString('diary_json', bigJson);
  }

  static DateTime? _parseAnyDate(String s) {
    final clean = s.split('T').first.trim();
    final iso = DateTime.tryParse(clean);
    if (iso != null) return iso;
    final parts = clean.split('.');
    if (parts.length == 3) {
      final d = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      final y = int.tryParse(parts[2]);
      if (d != null && m != null && y != null) return DateTime(y, m, d);
    }
    return null;
  }

  static String _typeLabel(int? typeId, String rawName) {
    final low = rawName.toLowerCase();
    if (low.contains('не готов')) return 'не готов';
    switch (typeId) {
      case 1: return 'работа на уроке';
      case 2: return 'контрольная работа';
      case 3: return 'домашнее задание';
      case 4: return 'самостоятельная работа';
      default: return 'ответ на уроке';
    }
  }

  static List<WeightedMark> _extractWeightedMarks(Map l, String shortDate) {
    final res = <WeightedMark>[];
    void addVal(dynamic v, int w) {
      if (v == null) return;
      final s = (v is Map ? (v['mark'] ?? v['value'] ?? v['grade']) : v).toString().trim();
      final p = int.tryParse(s);
      if (p != null && p >= 2 && p <= 5) {
        res.add(WeightedMark(value: p, weight: w > 0 ? w : 10, date: shortDate));
      }
    }

    if (l['assignments'] is List) {
      for (var a in l['assignments']) {
        if (a is Map && a['mark'] != null) {
          final w = int.tryParse((a['weight'] ?? a['mark']?['weight'] ?? 10).toString()) ?? 10;
          addVal(a['mark'], w);
        }
      }
    }
    if (res.isEmpty && l['marks'] is List) {
      for (var m in l['marks']) {
        addVal(m, 10);
      }
    }
    if (res.isEmpty && l['mark'] != null) addVal(l['mark'], 10);
    return res;
  }

  static Future<DiaryPayload?> parseSavedDiary() async {
    try {
      if (rawDiaryJson.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        rawDiaryJson = prefs.getString('diary_json') ?? '';
        studentNameCache = prefs.getString('student_name') ?? 'Ученик';
      }
      if (rawDiaryJson.isEmpty) return null;

      final dJson = json.decode(rawDiaryJson) as Map<String, dynamic>;
      const dayNames = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
      const monthNames = ['', 'янв', 'фев', 'мар', 'апр', 'май', 'июн', 'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'];

      final now = DateTime.now();
      final term2Start = DateTime(now.year, 11, 16);

      List<DaySchedule> days = [];
      Map<String, List<WeightedMark>> marksBySubject = {};
      int foundTodayIdx = 0;

      final weekDays = (dJson['weekDays'] ?? dJson['days'] ?? []) as List;
      for (int idx = 0; idx < weekDays.length; idx++) {
        final day = weekDays[idx];
        final dateStr = (day['date'] ?? '').toString();
        final dt = _parseAnyDate(dateStr);
        final isoNorm = dt != null
            ? '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}'
            : dateStr;

        if (dt != null && dt.year == now.year && dt.month == now.month && dt.day == now.day) {
          foundTodayIdx = days.length;
        }

        final isTerm2 = dt == null || !dt.isBefore(term2Start);
        final shortDate = dt != null ? '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}' : '';

        final lessons = (day['lessons'] ?? []) as List;
        List<LessonItem> rawItems = [];

        for (var l in lessons) {
          if (l is! Map) continue;
          final subj = l['subjectName']?.toString() ?? 'Предмет';
          marksBySubject.putIfAbsent(subj, () => []);

          final extracted = _extractWeightedMarks(l, shortDate);
          if (isTerm2) marksBySubject[subj]!.addAll(extracted);

          final assigns = (l['assignments'] ?? []) as List;
          List<String> hwParts = [];
          String topicStr = l['topic']?.toString() ?? '';
          String teacherStr = (l['teacher'] is Map ? l['teacher']['name'] : l['teacher'])?.toString() ?? l['teacherName']?.toString() ?? '';
          MarkDetail? foundMark;

          for (var a in assigns) {
            if (a is! Map) continue;
            final name = a['assignmentName']?.toString() ?? '';
            final typeId = a['typeId'] as int?;
            if (typeId == 3) {
              if (name.isNotEmpty) hwParts.add(name);
            } else if (name.isNotEmpty && topicStr.isEmpty) {
              topicStr = name;
            } else if (name.isNotEmpty) {
              hwParts.add(name);
            }

            final mObj = a['mark'];
            if (mObj != null) {
              final mStr = (mObj is Map ? (mObj['mark'] ?? mObj['value']) : mObj).toString();
              final reason = (mObj is Map ? mObj['comment']?.toString() : null) ?? _typeLabel(typeId, name);
              final w = int.tryParse((a['weight'] ?? 10).toString()) ?? 10;
              foundMark = MarkDetail(value: mStr, reason: reason.isEmpty ? _typeLabel(typeId, name) : reason, weight: w);
            }
          }

          if (foundMark == null && extracted.isNotEmpty) {
            foundMark = MarkDetail(value: '${extracted.first.value}', reason: 'ответ на уроке', weight: extracted.first.weight);
          }

          final st = l['startTime']?.toString() ?? '';
          final et = l['endTime']?.toString() ?? '';

          rawItems.add(LessonItem(
            num: l['number'] ?? (rawItems.length + 1),
            subject: subj,
            time: '$st – $et',
            startTime: st,
            endTime: et,
            room: l['room']?.toString() ?? '',
            teacher: teacherStr,
            topic: topicStr,
            homework: hwParts.isEmpty ? 'Домашнее задание не указано' : hwParts.join('\n'),
            markDetail: foundMark,
          ));
        }

        List<LessonItem> withWindows = [];
        for (int i = 0; i < rawItems.length; i++) {
          if (i > 0 && rawItems[i].num - rawItems[i - 1].num > 1) {
            withWindows.add(LessonItem(
              num: rawItems[i - 1].num + 1,
              subject: 'Окошко • Свободный урок',
              time: '${rawItems[i - 1].endTime} – ${rawItems[i].startTime}',
              startTime: rawItems[i - 1].endTime,
              endTime: rawItems[i].startTime,
              homework: 'Можно отдохнуть или повторить ДЗ',
              isWindow: true,
            ));
          }
          withWindows.add(rawItems[i]);
        }

        final label = dt != null ? '${dayNames[dt.weekday - 1]}, ${dt.day} ${monthNames[dt.month]}' : 'День ${idx + 1}';
        days.add(DaySchedule(label: label, dateIso: isoNorm, lessons: withWindows));
      }

      final subjectList = marksBySubject.entries
          .map((e) => SubjectGrades(subject: e.key, items: e.value))
          .toList()
        ..sort((a, b) => a.subject.compareTo(b.subject));

      return DiaryPayload(
        studentName: studentNameCache,
        days: days,
        todayIndex: foundTodayIdx,
        subjectGrades: subjectList,
      );
    } catch (_) {
      return null;
    }
  }
}
