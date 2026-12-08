import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';

class SgoApi {
  static final String host = 'https://' + 'sgo.' + 'cit73.ru';
  static String? accessToken;
  static String webCookies = '';
  static int? studentId;
  static List<Cookie> cookies = [];

  static HttpClient _client() => HttpClient()..badCertificateCallback = (c, h, p) => true;

  static String _md5(String input) => md5.convert(utf8.encode(input)).toString();

  static Future<Map<String, dynamic>> getInitialForm() async {
    final req = await _client().getUrl(Uri.parse('$host/webapi/prepareloginform'));
    req.headers.add('User-Agent', 'Mozilla/5.0 (Linux; Android 14)');
    final res = await req.close().timeout(const Duration(seconds: 10));
    final body = await res.transform(utf8.decoder).join();
    return json.decode(body) as Map<String, dynamic>;
  }

  static Future<List<dynamic>> getFormItems({
    required String lastName,
    required int cid,
    required int sid,
    required int pid,
    required int cn,
    required int sft,
    required int scid,
  }) async {
    final uri = Uri.parse('$host/webapi/loginform?LASTNAME=$lastName&cid=$cid&sid=$sid&pid=$pid&cn=$cn&sft=$sft&scid=$scid');
    final req = await _client().getUrl(uri);
    req.headers.add('User-Agent', 'Mozilla/5.0 (Linux; Android 14)');
    final res = await req.close().timeout(const Duration(seconds: 10));
    if (res.statusCode != 200) return [];
    final body = await res.transform(utf8.decoder).join();
    final data = json.decode(body) as Map<String, dynamic>;
    return (data['items'] as List?) ?? [];
  }

  static Future<String?> login({
    required int cid,
    required int sid,
    required int pid,
    required int cn,
    required int sft,
    required int scid,
    required String username,
    required String password,
  }) async {
    try {
      final c = _client();
      final authReq = await c.postUrl(Uri.parse('$host/webapi/auth/getdata'));
      final authRes = await authReq.close();
      cookies = authRes.cookies;
      final authJson = json.decode(await authRes.transform(utf8.decoder).join());

      final salt = authJson['salt'].toString();
      final lt = authJson['lt'].toString();
      final ver = authJson['ver'].toString();
      final pw2 = _md5(salt + _md5(password));
      final pw = pw2.substring(0, password.length);

      final loginReq = await c.postUrl(Uri.parse('$host/webapi/login'));
      loginReq.cookies.addAll(cookies);
      loginReq.headers.contentType = ContentType('application', 'x-www-form-urlencoded', charset: 'utf-8');

      final payload = 'LoginType=1&cid=$cid&sid=$sid&pid=$pid&cn=$cn&sft=$sft&scid=$scid'
          '&UN=${Uri.encodeComponent(username)}&PW=$pw&lt=$lt&pw2=$pw2&ver=$ver';
      loginReq.write(payload);

      final loginRes = await loginReq.close();
      if (loginRes.cookies.isNotEmpty) cookies = loginRes.cookies;
      final loginJson = json.decode(await loginRes.transform(utf8.decoder).join());

      if (loginJson['at'] != null) {
        accessToken = loginJson['at'].toString();
        await _fetchStudentId();
        return null;
      }
      return loginJson['message']?.toString() ?? 'Неверный логин или пароль';
    } catch (e) {
      return 'Ошибка сети: $e';
    }
  }

  static Future<void> _fetchStudentId() async {
    final req = await _client().getUrl(Uri.parse('$host/webapi/student/diary/init'));
    req.cookies.addAll(cookies);
    req.headers.add('at', accessToken ?? '');
    final res = await req.close();
    final data = json.decode(await res.transform(utf8.decoder).join());
    final students = data['students'] as List?;
    if (students != null && students.isNotEmpty) {
      studentId = students.first['studentId'];
    }
  }
}
