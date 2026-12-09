import 'expressive_loader.dart';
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
    final url = 'https://' + 'sgo.' + 'cit73.ru/';

    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent('Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36')
      ..addJavaScriptChannel(
        'YouSchoolBridge',
        onMessageReceived: (msg) async {
          if (_completed) return;
          try {
            final data = json.decode(msg.message);
            if (data['type'] == 'init' && data['name'] != null) {
              _studentName = data['name'].toString();
              setState(() => _status = 'Профиль: $_studentName • Ждём дневник...');
            } else if (data['type'] == 'status' && data['text'] != null) {
              setState(() => _status = data['text'].toString());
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
        if (window.__ysCloneXhr) return;
        window.__ysCloneXhr = true;

        function sendClone(origUrl, origHeaders, weekStart, weekEnd) {
          return new Promise(resolve => {
            try {
              const u = new URL(origUrl, location.origin);
              u.searchParams.set('weekStart', weekStart);
              u.searchParams.set('weekEnd', weekEnd);
              const x = new XMLHttpRequest();
              x.__ysInternal = true;
              x.open('GET', u.pathname + u.search, true);
              for (const [k, v] of Object.entries(origHeaders)) {
                x.setRequestHeader(k, v);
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

        const origOpen = XMLHttpRequest.prototype.open;
        const origSetHeader = XMLHttpRequest.prototype.setRequestHeader;
        const origSend = XMLHttpRequest.prototype.send;

        XMLHttpRequest.prototype.open = function(method, url) {
          this.__ysUrl = url ? url.toString() : '';
          this.__ysHdrs = {};
          return origOpen.apply(this, arguments);
        };

        XMLHttpRequest.prototype.setRequestHeader = function(k, v) {
          if (this.__ysHdrs) this.__ysHdrs[k] = v;
          return origSetHeader.apply(this, arguments);
        };

        XMLHttpRequest.prototype.send = function() {
          if (!this.__ysInternal) {
            this.addEventListener('load', async function() {
              try {
                if (this.__ysUrl.includes('/webapi/student/diary/init')) {
                  const j = JSON.parse(this.responseText);
                  const name = j.students && j.students[0] && j.students[0].nickName;
                  if (name) YouSchoolBridge.postMessage(JSON.stringify({ type: 'init', name: name }));
                }
                if (this.__ysUrl.includes('/webapi/student/diary?') && !window.__ysBusy) {
                  window.__ysBusy = true;
                  const firstJson = JSON.parse(this.responseText);
                  const weeks = [
                    ['2026-11-16', '2026-11-22'],
                    ['2026-11-23', '2026-11-29'],
                    ['2026-11-30', '2026-12-06'],
                    ['2026-12-07', '2026-12-13'],
                    ['2026-12-14', '2026-12-20']
                  ];
                  const responses = await Promise.all(
                    weeks.map(w => sendClone(this.__ysUrl, this.__ysHdrs, w[0], w[1]))
                  );
                  let allDays = (firstJson && firstJson.weekDays) ? [...firstJson.weekDays] : [];
                  for (const r of responses) {
                    if (r && r.weekDays) allDays = allDays.concat(r.weekDays);
                  }
                  const seen = new Set();
                  const unique = [];
                  for (const d of allDays) {
                    if (d && d.date && !seen.has(d.date)) {
                      seen.add(d.date);
                      unique.push(d);
                    }
                  }
                  unique.sort((a, b) => a.date.localeCompare(b.date));
                  YouSchoolBridge.postMessage(JSON.stringify({
                    type: 'status',
                    text: 'Загружено дней: ' + unique.length + ' • Готово!'
                  }));
                  YouSchoolBridge.postMessage(JSON.stringify({
                    type: 'full',
                    body: JSON.stringify({ weekDays: unique })
                  }));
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
        actions: [
          IconButton(
            tooltip: 'Обновить страницу',
            onPressed: () => _controller.reload(),
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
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
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_status.contains('Загружаем') || _status.contains('Профиль:'))
            Container(
              color: Theme.of(context).colorScheme.surface.withOpacity(0.92),
              child: Center(child: ExpressiveLoadingIndicator(size: 80, label: _status)),
            ),
        ],
      ),
    );
  }
}
