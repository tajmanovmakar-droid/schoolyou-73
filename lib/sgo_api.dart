import 'dart:convert';
import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

class LessonItem {
  final int num;
  final String subject;
  final String time;
  final String room;
  final String homework;
  final String mark;

  LessonItem({
    required this.num,
    required this.subject,
    required this.time,
    required this.room,
    required this.homework,
    required this.mark,
  });
}

class DiaryPayload {
  final String studentName;
  final List<LessonItem> todayLessons;
  final List<int> allMarks;

  DiaryPayload({
    required this.studentName,
    required this.todayLessons,
    required this.allMarks,
  });
}

class SgoApi {
  static final String host = 'https://' + 'sgo.' + 'cit73.ru';
  static String? accessToken;
  static String webCookies = '';
  static int? studentId;
  static List<Cookie> cookies = [];

  static HttpClient _client() => HttpClient()..badCertificateCallback = (c, h, p) => true;

  static Future<DiaryPayload?> fetchRealDiary() async {
    try {
      if (webCookies.isEmpty) {
        final prefs = await SharedPreferences.getInstance();
        webCookies = prefs.getString('sgo_cookies') ?? '';
      }
      if (webCookies.isEmpty && accessToken == null) return null;

      final c = _client();
      final initReq = await c.getUrl(Uri.parse('$host/webapi/student/diary/init'));
      if (webCookies.isNotEmpty) initReq.headers.add('Cookie', webCookies);
      if (accessToken != null) initReq.headers.add('at', accessToken!);
      initReq.headers.add('User-Agent', 'Mozilla/5.0 (Linux; Android 14)');

      final initRes = await initReq.close().timeout(const Duration(seconds: 10));
      if (initRes.statusCode != 200) return null;
      final initJson = json.decode(await initRes.transform(utf8.decoder).join());

      final students = initJson['students'] as List? ?? [];
      if (students.isEmpty) return null;

      final st = students.first;
      studentId = st['studentId'];
      final studentName = st['nickName']?.toString() ?? 'Ученик 73';

      final now = DateTime.now();
      final monday = now.subtract(Duration(days: now.weekday - 1));
      final sunday = monday.add(const Duration(days: 6));
      String fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

      final diaryUrl = '$host/webapi/student/diary?studentId=$studentId&weekStart=${fmt(monday)}&weekEnd=${fmt(sunday)}&withLaAssigns=true';
      final dReq = await c.getUrl(Uri.parse(diaryUrl));
      if (webCookies.isNotEmpty) dReq.headers.add('Cookie', webCookies);
      if (accessToken != null) dReq.headers.add('at', accessToken!);
      dReq.headers.add('User-Agent', 'Mozilla/5.0 (Linux; Android 14)');

      final dRes = await dReq.close().timeout(const Duration(seconds: 10));
      if (dRes.statusCode != 200) return null;
      final dJson = json.decode(await dRes.transform(utf8.decoder).join());

      final todayStr = fmt(now);
      final weekDays = dJson['weekDays'] as List? ?? [];
      List<LessonItem> todayLessons = [];
      List<int> allMarks = [];

      for (var day in weekDays) {
        final dateStr = (day['date'] ?? '').toString();
        final lessons = day['lessons'] as List? ?? [];
        for (var l in lessons) {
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
              if (parsed != null && parsed >= 2 && parsed <= 5) allMarks.add(parsed);
            }
          }

          if (dateStr.startsWith(todayStr) || todayLessons.isEmpty) {
            todayLessons.add(LessonItem(
              num: l['number'] ?? (todayLessons.length + 1),
              subject: l['subjectName']?.toString() ?? 'Предмет',
              time: '${l['startTime'] ?? ''} – ${l['endTime'] ?? ''}',
              room: l['room']?.toString() ?? '',
              homework: hwParts.isEmpty ? 'Домашнее задание не указано' : hwParts.join('\n'),
              mark: dayMark,
            ));
          }
        }
        if (dateStr.startsWith(todayStr) && todayLessons.isNotEmpty) break;
      }

      return DiaryPayload(
        studentName: studentName,
        todayLessons: todayLessons,
        allMarks: allMarks.isEmpty ? List<int>.of([5, 4, 5]) : allMarks,
      );
    } catch (_) {
      return null;
    }
  }
}
