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

  LessonItem({
    required this.num,
    required this.subject,
    required this.time,
    required this.startTime,
    required this.endTime,
    required this.room,
    required this.homework,
    required this.mark,
  });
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
}

class DiaryPayload {
  final String studentName;
  final List<DaySchedule> days;
  final List<SubjectGrades> subjectGrades;

  DiaryPayload({
    required this.studentName,
    required this.days,
    required this.subjectGrades,
  });
}

class SgoApi {
  static String rawDiaryJson = '';
  static String studentNameCache = 'Ученик';

  static Future<void> saveSessionData(String name, String diaryJson) async {
    studentNameCache = name;
    rawDiaryJson = diaryJson;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('student_name', name);
    await prefs.setString('diary_json', diaryJson);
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
      final weekDays = dJson['weekDays'] as List? ?? [];
      const dayNames = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

      List<DaySchedule> days = [];
      Map<String, List<int>> marksBySubject = {};

      for (int idx = 0; idx < weekDays.length; idx++) {
        final day = weekDays[idx];
        final dateStr = (day['date'] ?? '').toString();
        final lessons = day['lessons'] as List? ?? [];
        List<LessonItem> dayItems = [];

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

          dayItems.add(LessonItem(
            num: l['number'] ?? (dayItems.length + 1),
            subject: subj,
            time: '$st – $et',
            startTime: st,
            endTime: et,
            room: l['room']?.toString() ?? '',
            homework: hwParts.isEmpty ? 'Домашнее задание не указано' : hwParts.join('\n'),
            mark: dayMark,
          ));
        }

        final dt = DateTime.tryParse(dateStr);
        final label = dt != null ? '${dayNames[dt.weekday - 1]}, ${dt.day}' : 'День ${idx + 1}';
        days.add(DaySchedule(label: label, dateIso: dateStr, lessons: dayItems));
      }

      final subjectList = marksBySubject.entries
          .map((e) => SubjectGrades(subject: e.key, marks: e.value))
          .toList()
        ..sort((a, b) => a.subject.compareTo(b.subject));

      return DiaryPayload(
        studentName: studentNameCache,
        days: days,
        subjectGrades: subjectList,
      );
    } catch (_) {
      return null;
    }
  }
}
