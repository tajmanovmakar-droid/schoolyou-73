import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'pin_screen.dart';
import 'sgo_api.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _morphCtrl;

  @override
  void initState() {
    super.initState();
    _morphCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 7))..repeat();
  }

  @override
  void dispose() {
    _morphCtrl.dispose();
    super.dispose();
  }

  Future<void> _openEsiaWebView(BuildContext context) async {
    HapticFeedback.mediumImpact();
    await WebViewCookieManager().clearCookies();
    if (!context.mounted) return;
    Navigator.push(context, MaterialPageRoute(builder: (_) => const EsiaWebViewScreen()));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              const SizedBox(height: 16),
              const Text('YOUSchool', style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900, letterSpacing: -1.2)),
              const Spacer(),
              AnimatedBuilder(
                animation: _morphCtrl,
                builder: (_, __) => SizedBox(
                  width: 176,
                  height: 176,
                  child: CustomPaint(
                    painter: _SlowBlobPainter(color: cs.primaryContainer, phase: _morphCtrl.value * 2 * pi),
                    child: Center(child: Icon(Icons.school_rounded, size: 74, color: cs.onPrimaryContainer)),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(22)),
                child: Row(
                  children: [
                    Icon(Icons.verified_user_rounded, color: cs.primary, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Вход абсолютно безопасен. Приложение не сохраняет пароли — вся авторизация и информация остаются в пределах официальных органов (ЕСИА).',
                        style: TextStyle(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.35),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 60), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
                onPressed: () => _openEsiaWebView(context),
                icon: const Icon(Icons.login_rounded),
                label: const Text('Войти через Госуслуги', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 8),
              Text('Ульяновская область • Электронный дневник Material Design 3', style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant.withOpacity(0.75))),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlowBlobPainter extends CustomPainter {
  final Color color;
  final double phase;
  _SlowBlobPainter({required this.color, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final center = Offset(size.width / 2, size.height / 2);
    final baseR = size.width * 0.42;
    final path = Path();
    for (int i = 0; i <= 120; i++) {
      final a = (i / 120) * 2 * pi;
      final r = baseR + sin(3 * a + phase) * 6.5 + cos(4 * a - phase * 0.8) * 5.5;
      final x = center.dx + r * cos(a);
      final y = center.dy + r * sin(a);
      i == 0 ? path.moveTo(x, y) : path.lineTo(x, y);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(_SlowBlobPainter old) => old.phase != phase;
}

class EsiaWebViewScreen extends StatefulWidget {
  const EsiaWebViewScreen({super.key});
  @override
  State<EsiaWebViewScreen> createState() => _EsiaWebViewScreenState();
}

class _EsiaWebViewScreenState extends State<EsiaWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _completed = false;
  String _status = 'Войдите через Госуслуги...';
  String _studentName = 'Ученик';

  @override
  void initState() {
    super.initState();
    final url = 'https://' + 'sgo.' + 'cit73.ru/authorize/login';

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'YouSchoolBridge',
        onMessageReceived: (msg) async {
          if (_completed) return;
          try {
            final data = json.decode(msg.message);
            if (data['type'] == 'init' && data['name'] != null) {
              _studentName = data['name'].toString();
              setState(() => _status = 'Профиль: $_studentName • Загружаем весь триместр...');
            } else if (data['type'] == 'full' && data['body'] != null) {
              _completed = true;
              await SgoApi.saveSessionData(_studentName, data['body'].toString());
              if (!mounted) return;
              HapticFeedback.mediumImpact();
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const PinScreen(isSetup: true)),
                (_) => false,
              );
            }
          } catch (_) {}
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) async {
            setState(() => _isLoading = true);
            await _injectSniffer();
          },
          onPageFinished: (_) async {
            setState(() => _isLoading = false);
            await _injectSniffer();
          },
        ),
      )
      ..loadRequest(Uri.parse(url));
  }

  Future<void> _injectSniffer() async {
    const js = '''
      (function() {
        if (window.__ysDirectTerm) return;
        window.__ysDirectTerm = true;
        window.__ysHeaders = {};

        const origSetHeader = XMLHttpRequest.prototype.setRequestHeader;
        XMLHttpRequest.prototype.setRequestHeader = function(k, v) {
          if (!this.__ysSkip) window.__ysHeaders[k] = v;
          return origSetHeader.apply(this, arguments);
        };

        function xhrGet(url, hdrs) {
          return new Promise(resolve => {
            try {
              const x = new XMLHttpRequest();
              x.__ysSkip = true;
              x.open('GET', url, true);
              x.withCredentials = true;
              for (const k in hdrs) {
                try { origSetHeader.call(x, k, hdrs[k]); } catch(_) {}
              }
              const at = sessionStorage.getItem('at') || localStorage.getItem('at');
              if (at && !hdrs['at']) {
                try { origSetHeader.call(x, 'at', at); } catch(_) {}
              }
              x.onload = () => {
                if (x.status === 200) {
                  try { resolve(JSON.parse(x.responseText)); } catch(_) { resolve(null); }
                } else resolve(null);
              };
              x.onerror = () => resolve(null);
              x.send();
            } catch(_) { resolve(null); }
          });
        }

        async function loadAllWeeks(fallbackText, urlStr) {
          try {
            const u = new URL(urlStr, location.origin);
            const stId = u.searchParams.get('studentId');
            const wStartStr = u.searchParams.get('weekStart');
            const baseDate = wStartStr ? new Date(wStartStr) : new Date();
            if (!stId || isNaN(baseDate.getTime())) {
              YouSchoolBridge.postMessage(JSON.stringify({ type: 'full', body: fallbackText }));
              return;
            }
            const fmt = d => d.toISOString().slice(0, 10);
            const hdrs = Object.assign({}, window.__ysHeaders);
            const tasks = [];

            for (let w = -6; w <= 3; w++) {
              const s = new Date(baseDate.getTime() + w * 7 * 24 * 3600 * 1000);
              const e = new Date(s.getTime() + 6 * 24 * 3600 * 1000);
              tasks.push(xhrGet('/webapi/student/diary?studentId=' + stId + '&weekStart=' + fmt(s) + '&weekEnd=' + fmt(e) + '&withLaAssigns=true', hdrs));
            }

            const results = await Promise.all(tasks);
            let allDays = [];
            try {
              const fb = JSON.parse(fallbackText);
              if (fb && fb.weekDays) allDays = allDays.concat(fb.weekDays);
            } catch(_) {}

            for (const j of results) {
              if (j && j.weekDays) allDays = allDays.concat(j.weekDays);
            }

            const seen = new Set();
            const uniqueDays = [];
            for (const d of allDays) {
              if (d && d.date && !seen.has(d.date)) {
                seen.add(d.date);
                uniqueDays.push(d);
              }
            }
            uniqueDays.sort((a, b) => a.date.localeCompare(b.date));
            YouSchoolBridge.postMessage(JSON.stringify({ type: 'full', body: JSON.stringify({ weekDays: uniqueDays }) }));
          } catch (e) {
            YouSchoolBridge.postMessage(JSON.stringify({ type: 'full', body: fallbackText }));
          }
        }

        const origOpen = XMLHttpRequest.prototype.open;
        const origSend = XMLHttpRequest.prototype.send;
        XMLHttpRequest.prototype.open = function(method, url) {
          this.__ysUrl = url ? url.toString() : '';
          return origOpen.apply(this, arguments);
        };
        XMLHttpRequest.prototype.send = function() {
          if (!this.__ysSkip) {
            this.addEventListener('load', function() {
              try {
                if (this.__ysUrl.includes('/webapi/student/diary/init')) {
                  const j = JSON.parse(this.responseText);
                  const name = j.students && j.students[0] && j.students[0].nickName;
                  if (name) YouSchoolBridge.postMessage(JSON.stringify({ type: 'init', name: name }));
                }
                if (this.__ysUrl.includes('/webapi/student/diary?') && !window.__ysCaught) {
                  window.__ysCaught = true;
                  loadAllWeeks(this.responseText, this.__ysUrl);
                }
              } catch (e) {}
            });
          }
          return origSend.apply(this, arguments);
        };
      })();
    ''';
    await _controller.runJavaScript(js);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Вход через Госуслуги', style: TextStyle(fontSize: 17)),
            Text(_status, style: const TextStyle(fontSize: 11)),
          ],
        ),
        bottom: _isLoading
            ? const PreferredSize(preferredSize: Size.fromHeight(3), child: LinearProgressIndicator())
            : null,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
