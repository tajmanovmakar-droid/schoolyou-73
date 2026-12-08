import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'pin_screen.dart';
import 'sgo_api.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  Future<void> _openEsiaWebView(BuildContext context) async {
    HapticFeedback.mediumImpact();
    await WebViewCookieManager().clearCookies();
    if (!context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const EsiaWebViewScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cs.primaryContainer,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(Icons.school_rounded, size: 40, color: cs.onPrimaryContainer),
              ),
              const SizedBox(height: 20),
              const Text('YouSchool 2.0', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                'Ульяновская область • Расписание на полгода и оценки за триместр',
                style: TextStyle(fontSize: 15, color: cs.onSurfaceVariant, height: 1.4),
              ),
              const Spacer(),
              FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(double.infinity, 60),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                ),
                onPressed: () => _openEsiaWebView(context),
                icon: const Icon(Icons.login_rounded),
                label: const Text('Войти через Госуслуги', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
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
              setState(() => _status = 'Профиль: $_studentName • Грузим оценки и расписание...');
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
          onPageStarted: (_) => setState(() => _isLoading = true),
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
        if (window.__ysHooked4) return;
        window.__ysHooked4 = true;

        async function collectTrimesterAndSchedule(fallbackText, urlStr) {
          try {
            const u = new URL(urlStr, location.origin);
            const stId = u.searchParams.get('studentId');
            if (!stId) {
              YouSchoolBridge.postMessage(JSON.stringify({ type: 'full', body: fallbackText }));
              return;
            }
            const fmt = d => d.toISOString().slice(0, 10);
            const now = new Date();
            let allDays = [];

            // Загружаем по 14 дней за последние 5 недель (весь 2-й триместр) + 6 недель вперёд
            for (let offset = -42; offset <= 42; offset += 14) {
              const s = new Date(now.getTime() + offset * 24 * 3600 * 1000);
              const e = new Date(s.getTime() + 13 * 24 * 3600 * 1000);
              const r = await fetch('/webapi/student/diary?studentId=' + stId + '&weekStart=' + fmt(s) + '&weekEnd=' + fmt(e) + '&withLaAssigns=true', { credentials: 'include' });
              if (r.ok) {
                const j = await r.json();
                if (j.weekDays) allDays = allDays.concat(j.weekDays);
              }
            }

            // Убираем дубликаты дней по дате
            const seen = new Set();
            const uniqueDays = [];
            for (const d of allDays) {
              if (!seen.has(d.date)) {
                seen.add(d.date);
                uniqueDays.push(d);
              }
            }
            uniqueDays.sort((a, b) => a.date.localeCompare(b.date));
            const payload = uniqueDays.length > 0 ? JSON.stringify({ weekDays: uniqueDays }) : fallbackText;
            YouSchoolBridge.postMessage(JSON.stringify({ type: 'full', body: payload }));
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
          this.addEventListener('load', function() {
            try {
              if (this.__ysUrl.includes('/webapi/student/diary/init')) {
                const j = JSON.parse(this.responseText);
                const name = j.students && j.students[0] && j.students[0].nickName;
                if (name) YouSchoolBridge.postMessage(JSON.stringify({ type: 'init', name: name }));
              }
              if (this.__ysUrl.includes('/webapi/student/diary?') && !window.__ysCaught) {
                window.__ysCaught = true;
                collectTrimesterAndSchedule(this.responseText, this.__ysUrl);
              }
            } catch (e) {}
          });
          return origSend.apply(this, arguments);
        };

        const origFetch = window.fetch;
        window.fetch = async function() {
          const res = await origFetch.apply(this, arguments);
          try {
            const url = (arguments[0] && arguments[0].url) ? arguments[0].url : arguments[0].toString();
            if (url.includes('/webapi/student/diary/init')) {
              const clone = res.clone();
              const j = await clone.json();
              const name = j.students && j.students[0] && j.students[0].nickName;
              if (name) YouSchoolBridge.postMessage(JSON.stringify({ type: 'init', name: name }));
            }
            if (url.includes('/webapi/student/diary?') && !window.__ysCaught) {
              window.__ysCaught = true;
              const clone = res.clone();
              const txt = await clone.text();
              collectTrimesterAndSchedule(txt, url);
            }
          } catch (e) {}
          return res;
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
