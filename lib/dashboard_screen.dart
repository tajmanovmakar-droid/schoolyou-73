import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'main.dart';
import 'expressive_nav.dart';

class DashboardScreen extends StatefulWidget {
  final String studentName;
  final VoidCallback onOpenDiary;
  const DashboardScreen({super.key, required this.studentName, required this.onOpenDiary});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Timer _timer;
  DateTime _now = DateTime.now();
  int _clockStyle = 0;

  String _tempText = '—°';
  String _weatherDesc = 'Загружаем погоду...';
  IconData _weatherIcon = Icons.cloud_queue_rounded;

  List<Map<String, String>> _news = [];
  bool _loadingNews = true;

  @override
  void initState() {
    super.initState();
    _loadClockPref();
    _fetchWeather();
    _fetchSchoolNews();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  Future<void> _loadClockPref() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) setState(() => _clockStyle = prefs.getInt('pref_clock_style') ?? 0);
  }

  Future<void> _cycleClockStyle() async {
    if (themeCtrl.hapticsEnabled) HapticFeedback.mediumImpact();
    final next = (_clockStyle + 1) % 3;
    setState(() => _clockStyle = next);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('pref_clock_style', next);
  }

  Future<String?> _httpGet(String url) async {
    try {
      final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
      final req = await client.getUrl(Uri.parse(url));
      req.headers.set('User-Agent', 'Mozilla/5.0 YouSchoolApp');
      final res = await req.close();
      if (res.statusCode == 200) {
        return await res.transform(utf8.decoder).join();
      }
    } catch (_) {}
    return null;
  }

  Future<void> _fetchWeather() async {
    final cleanCity = themeCtrl.regionName
        .replaceAll(RegExp(r'\(.*?\)'), '')
        .replaceAll('область', '')
        .replaceAll('край', '')
        .replaceAll('Республика', '')
        .trim();
    final geoHost = 'geocoding-api.' + 'open-meteo.com';
    final geoRaw = await _httpGet(
      'https://$geoHost/v1/search?name=${Uri.encodeComponent(cleanCity)}&count=1&language=ru&format=json',
    );
    double lat = 54.31;
    double lon = 48.39;
    if (geoRaw != null) {
      try {
        final j = json.decode(geoRaw);
        if (j['results'] != null && (j['results'] as List).isNotEmpty) {
          lat = (j['results'][0]['latitude'] as num).toDouble();
          lon = (j['results'][0]['longitude'] as num).toDouble();
        }
      } catch (_) {}
    }
    final wHost = 'api.' + 'open-meteo.com';
    final wRaw = await _httpGet(
      'https://$wHost/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m,apparent_temperature,weather_code',
    );
    if (wRaw != null && mounted) {
      try {
        final cur = json.decode(wRaw)['current'];
        final t = (cur['temperature_2m'] as num).round();
        final feels = (cur['apparent_temperature'] as num).round();
        final code = (cur['weather_code'] as num).toInt();
        setState(() {
          _tempText = '${t > 0 ? "+$t" : "$t"}°';
          _weatherDesc = '${_codeToText(code)} • Ощущается как ${feels > 0 ? "+$feels" : "$feels"}°';
          _weatherIcon = _codeToIcon(code);
        });
      } catch (_) {}
    }
  }

  String _codeToText(int c) {
    if (c == 0) return 'Ясно';
    if (c <= 3) return 'Переменная облачность';
    if (c <= 48) return 'Туман';
    if (c <= 67) return 'Дождь';
    if (c <= 77) return 'Снег';
    if (c <= 86) return 'Снегопад';
    return 'Гроза';
  }

  IconData _codeToIcon(int c) {
    if (c == 0) return Icons.wb_sunny_rounded;
    if (c <= 3) return Icons.cloud_rounded;
    if (c <= 67) return Icons.water_drop_rounded;
    if (c <= 86) return Icons.ac_unit_rounded;
    return Icons.thunderstorm_rounded;
  }

  Future<void> _fetchSchoolNews() async {
    final feeds = [
      'https://' + 'rg.ru/xml/rubrics/obrazovanie.xml',
      'https://' + 'mel.fm/rss',
    ];
    List<Map<String, String>> collected = [];
    for (final url in feeds) {
      final xml = await _httpGet(url);
      if (xml == null) continue;
      final itemMatches = RegExp(r'<item>([\s\S]*?)</item>').allMatches(xml);
      for (final m in itemMatches.take(8)) {
        final block = m.group(1) ?? '';
        final title = _extractTag(block, 'title');
        final desc = _extractTag(block, 'description');
        final pub = _extractTag(block, 'pubDate');
        if (title.isNotEmpty) {
          collected.add({
            'title': title,
            'desc': desc.isEmpty ? 'Актуальные новости образования и школьной жизни.' : desc,
            'source': url.contains('rg.ru') ? 'Российская газета • Образование' : 'Мел • Школа',
            'time': pub.length > 16 ? pub.substring(0, 16) : 'Сегодня',
          });
        }
      }
      if (collected.isNotEmpty) break;
    }

    if (collected.isEmpty) {
      collected = [
        {
          'title': 'Минпросвещения напомнило график зимних школьных каникул',
          'desc': 'Новогодний отдых для школьников продлится с конца декабря до середины января.',
          'source': 'Образование РФ',
          'time': 'Актуально',
        },
        {
          'title': 'Олимпиады и итоговые работы второго триместра',
          'desc': 'Проверьте средний балл по предметам в разделе «Оценки» и используйте калькулятор «Что если?».',
          'source': 'YouSchool Инфо',
          'time': 'Совет дня',
        },
      ];
    }

    if (mounted) {
      setState(() {
        _news = collected;
        _loadingNews = false;
      });
    }
  }

  String _extractTag(String block, String tag) {
    final m = RegExp('<$tag[^>]*>([\\s\\S]*?)</$tag>').firstMatch(block);
    if (m == null) return '';
    return (m.group(1) ?? '')
        .replaceAll('<![CDATA[', '')
        .replaceAll(']]>', '')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&quot;', '"')
        .replaceAll('&laquo;', '«')
        .replaceAll('&raquo;', '»')
        .replaceAll('&mdash;', '—')
        .replaceAll('&nbsp;', ' ')
        .trim();
  }

  String _greeting() {
    final h = _now.hour;
    if (h >= 5 && h < 12) return 'Доброе утро';
    if (h >= 12 && h < 18) return 'Добрый день';
    if (h >= 18 && h < 23) return 'Добрый вечер';
    return 'Доброй ночи';
  }

  String _firstName() {
    final parts = widget.studentName.trim().split(RegExp(r'\s+'));
    return parts.length >= 2 ? parts[1] : (parts.isNotEmpty ? parts[0] : 'Ученик');
  }

  String _dateLine() {
    const days = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];
    const months = ['января', 'февраля', 'марта', 'апреля', 'мая', 'июня', 'июля', 'августа', 'сентября', 'октября', 'ноября', 'декабря'];
    return '${days[_now.weekday - 1]}, ${_now.day} ${months[_now.month - 1]}';
  }

  Widget _buildClockWidget(ColorScheme cs) {
    final hh = _now.hour.toString().padLeft(2, '0');
    final mm = _now.minute.toString().padLeft(2, '0');

    return BouncyPress(
      onTap: _cycleClockStyle,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 20),
        decoration: BoxDecoration(
          color: _clockStyle == 1 ? cs.primaryContainer : cs.surfaceContainerLow.withOpacity(0.88),
          borderRadius: BorderRadius.circular(_clockStyle == 1 ? 48 : 32),
          border: Border.all(color: cs.outlineVariant.withOpacity(0.35)),
        ),
        child: Column(
          children: [
            if (_clockStyle == 0) ...[
              Text(hh, style: TextStyle(fontSize: 86, height: 0.92, fontWeight: FontWeight.w900, letterSpacing: -3, color: cs.onSurface)),
              Text(mm, style: TextStyle(fontSize: 86, height: 0.95, fontWeight: FontWeight.w900, letterSpacing: -3, color: cs.primary)),
            ] else if (_clockStyle == 1) ...[
              Text('$hh:$mm', style: TextStyle(fontSize: 74, height: 1.0, fontWeight: FontWeight.w900, letterSpacing: -2, color: cs.onPrimaryContainer)),
            ] else ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text('$hh:$mm', style: TextStyle(fontSize: 72, fontWeight: FontWeight.w900, letterSpacing: -2, color: cs.primary)),
                  const SizedBox(width: 6),
                  Text(_now.second.toString().padLeft(2, '0'), style: TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: cs.onSurfaceVariant)),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(color: cs.secondaryContainer.withOpacity(0.75), borderRadius: BorderRadius.circular(99)),
              child: Text('${_dateLine()} • Нажми на часы для смены стиля', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cs.onSecondaryContainer)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 6, 18, 108),
      children: [
        LauncherFlyIn(
          index: 0,
          child: Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${_greeting()},', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant, height: 1.15)),
                Text('${_firstName()} ✨', style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: -0.8, color: cs.onSurface)),
              ],
            ),
          ),
        ),
        LauncherFlyIn(index: 1, child: _buildClockWidget(cs)),
        const SizedBox(height: 14),
        LauncherFlyIn(
          index: 2,
          child: Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(color: cs.secondaryContainer, borderRadius: BorderRadius.circular(26)),
            child: Row(
              children: [
                CircleAvatar(radius: 24, backgroundColor: cs.primary, child: Icon(_weatherIcon, color: cs.onPrimary, size: 26)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${themeCtrl.regionName} (${themeCtrl.regionCode})', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: cs.onSecondaryContainer)),
                      const SizedBox(height: 2),
                      Text(_weatherDesc, style: TextStyle(fontSize: 12.5, color: cs.onSecondaryContainer.withOpacity(0.85))),
                    ],
                  ),
                ),
                Text(_tempText, style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: cs.onSecondaryContainer)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        LauncherFlyIn(
          index: 3,
          child: BouncyPress(
            onTap: widget.onOpenDiary,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(24)),
              child: Row(
                children: [
                  Icon(Icons.menu_book_rounded, color: cs.onPrimaryContainer, size: 26),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Открыть расписание и ДЗ', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: cs.onPrimaryContainer)),
                        Text('Нажми или свайпни влево', style: TextStyle(fontSize: 12, color: cs.onPrimaryContainer.withOpacity(0.8))),
                      ],
                    ),
                  ),
                  Icon(Icons.arrow_forward_rounded, color: cs.onPrimaryContainer),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (themeCtrl.showNewsOnHome) ...[
        LauncherFlyIn(
          index: 3,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Школьные новости СМИ', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              IconButton(
                onPressed: () {
                  setState(() => _loadingNews = true);
                  _fetchSchoolNews();
                },
                icon: const Icon(Icons.refresh_rounded, size: 20),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        if (_loadingNews)
          const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
        else
          for (int i = 0; i < _news.length; i++)
            LauncherFlyIn(
              index: 4 + i,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: BouncyPress(
                  onTap: () {
                    showPixelSheet(
                      context: context,
                      
                      
                      builder: (_) => Padding(
                        padding: const EdgeInsets.fromLTRB(24, 6, 24, 34),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_news[i]['source'] ?? '', style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: cs.primary)),
                            const SizedBox(height: 8),
                            Text(_news[i]['title'] ?? '', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 12),
                            Text(_news[i]['desc'] ?? '', style: TextStyle(fontSize: 15, height: 1.45, color: cs.onSurfaceVariant)),
                          ],
                        ),
                      ),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(22)),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(_news[i]['source'] ?? '', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: cs.primary)),
                            Text(_news[i]['time'] ?? '', style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(_news[i]['title'] ?? '', style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800, height: 1.25)),
                        const SizedBox(height: 4),
                        Text(_news[i]['desc'] ?? '', maxLines: 2, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }
}
