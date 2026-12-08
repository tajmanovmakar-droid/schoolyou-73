import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class LessonItem {
  final int num;
  final String subject;
  final String time;
  final String startTime;
  final String endTime;
  final String room;
  final String homework;
  final String mark;
  final bool isWindow;

  LessonItem({
    required this.num,
    required this.subject,
    required this.time,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.homework,
    required this.mark,
    this.isWindow = false,
  });

  String get uid => '${subject}_$num';
}

class DaySchedule {
  final String label;
  final String dateIso;
  final List<LessonItem> lessons;

  DaySchedule({required this.label, required this.dateIso, required this.lessons});
}

class SubjectGrades {
  final String subject;
  final List<int> marks;

  SubjectGrades({required this.subject, required this.marks});

  double get average => marks.isEmpty ? 0.0 : marks.reduce((a, b) => a + b) / marks.length;

  int fivesNeededFor(double target) {
    if (marks.isEmpty || average >= target) return 0;
    int sum = marks.reduce((a, b) => a + b);
    int count = marks.length;
    int added = 0;
    while ((sum / count) < target && added < 30) {
      sum += 5;
      count += 1;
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

  DiaryPayload({
    required this.studentName,
    required this.days,
    required this.todayIndex,
    required this.subjectGrades,
  });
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
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      List<DaySchedule> days = [];
      Map<String, List<int>> marksBySubject = {};
      int foundTodayIdx = 0;

      final weekDays = dJson['weekDays'] as List? ?? [];
      for (int idx = 0; idx < weekDays.length; idx++) {
        final day = weekDays[idx];
        final dateStr = (day['date'] ?? '').toString();
        if (dateStr.startsWith(todayStr)) foundTodayIdx = days.length;

        final lessons = day['lessons'] as List? ?? [];
        List<LessonItem> rawItems = [];

        for (var l in lessons) {
          final subj = l['subjectName']?.toString() ?? 'Предмет';
          marksBySubject.putIfAbsent(subj, () => []);
          final assigns = l['assignments'] as List? ?? [];
          List<String> hwParts = [];
          String dayMark = '';

          for (var a in assigns) {
            final name = a['assignmentName']?.toString() ?? '';
            if (name.isNotEmpty) hwParts.add(name);
            final m = a['mark']?['mark'];
            if (m != null) {
              dayMark = m.toString();
              final parsed = int.tryParse(dayMark);
              if (parsed != null && parsed >= 2 && parsed <= 5) {
                marksBySubject[subj]!.add(parsed);
              }
            }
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
            homework: hwParts.isEmpty ? 'Домашнее задание не указано' : hwParts.join('\n'),
            mark: dayMark,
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
              room: '',
              homework: 'Можно отдохнуть или повторить ДЗ',
              mark: '',
              isWindow: true,
            ));
          }
          withWindows.add(rawItems[i]);
        }

        final dt = DateTime.tryParse(dateStr);
        final label = dt != null ? '${dayNames[dt.weekday - 1]}, ${dt.day} ${monthNames[dt.month]}' : 'День ${idx + 1}';
        days.add(DaySchedule(label: label, dateIso: dateStr, lessons: withWindows));
      }

      final subjectList = marksBySubject.entries
          .map((e) => SubjectGrades(subject: e.key, marks: e.value))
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
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      List<DaySchedule> days = [];
      Map<String, List<int>> marksBySubject = {};
      int foundTodayIdx = 0;

      final weekDays = dJson['weekDays'] as List? ?? [];
      for (int idx = 0; idx < weekDays.length; idx++) {
        final day = weekDays[idx];
        final dateStr = (day['date'] ?? '').toString();
        if (dateStr.startsWith(todayStr)) foundTodayIdx = days.length;

        final lessons = day['lessons'] as List? ?? [];
        List<LessonItem> rawItems = [];

        for (var l in lessons) {
          final subj = l['subjectName']?.toString() ?? 'Предмет';
          marksBySubject.putIfAbsent(subj, () => []);
          final assigns = l['assignments'] as List? ?? [];
          List<String> hwParts = [];
          String topicStr = l['topic']?.toString() ?? '';
          String teacherStr = l['teacher']?['name']?.toString() ?? '';
          MarkDetail? foundMark;

          for (var a in assigns) {
            final name = a['assignmentName']?.toString() ?? '';
            final typeId = a['typeId'] as int?;
            if (typeId == 3) {
              if (name.isNotEmpty) hwParts.add(name);
            } else if (name.isNotEmpty && topicStr.isEmpty) {
              topicStr = name;
            } else if (name.isNotEmpty) {
              hwParts.add(name);
            }

            final m = a['mark']?['mark'];
            if (m != null) {
              final mStr = m.toString();
              final reason = a['mark']?['comment']?.toString() ?? _typeLabel(typeId, name);
              foundMark = MarkDetail(value: mStr, reason: reason.isEmpty ? _typeLabel(typeId, name) : reason);
              final parsed = int.tryParse(mStr);
              if (parsed != null && parsed >= 2 && parsed <= 5) {
                marksBySubject[subj]!.add(parsed);
              }
            }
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

        final dt = DateTime.tryParse(dateStr);
        final label = dt != null ? '${dayNames[dt.weekday - 1]}, ${dt.day} ${monthNames[dt.month]}' : 'День ${idx + 1}';
        days.add(DaySchedule(label: label, dateIso: dateStr, lessons: withWindows));
      }

      final subjectList = marksBySubject.entries
          .map((e) => SubjectGrades(subject: e.key, marks: e.value))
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
