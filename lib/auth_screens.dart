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
              const Text('YouSchool', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              Text(
                'Ульяновская область • Электронный дневник в стиле Material Design 3',
                style: TextStyle(fontSize: 15, color: cs.onSurfaceVariant, height: 1.4),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Row(
                  children: [
                    Icon(Icons.verified_user_rounded, color: cs.primary),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Безопасный вход через официальный портал Госуслуг (ЕСИА) без передачи пароля приложению',
                        style: TextStyle(fontSize: 13, color: cs.onSurfaceVariant),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    final url = 'https://' + 'sgo.' + 'cit73.ru/authorize/login';
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _isLoading = true),
          onPageFinished: (_) => setState(() => _isLoading = false),
        ),
      )
      ..loadRequest(Uri.parse(url));

    _pollTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_completed) _tryGrabDiary();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _tryGrabDiary() async {
    try {
      final now = DateTime.now();
      final monday = now.subtract(Duration(days: now.weekday - 1));
      final sunday = monday.add(const Duration(days: 6));
      String fmt(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

      final js = '''
        (async function() {
          try {
            if (!location.hostname.includes('cit73.ru')) return '';
            const at = sessionStorage.getItem('at') || localStorage.getItem('at') || '';
            const headers = at ? { 'at': at } : {};
            const initRes = await fetch('/webapi/student/diary/init', { credentials: 'include', headers });
            if (!initRes.ok) return '';
            const initData = await initRes.json();
            const st = initData.students && initData.students[0];
            if (!st) return '';
            const dRes = await fetch('/webapi/student/diary?studentId=' + st.studentId + '&weekStart=${fmt(monday)}&weekEnd=${fmt(sunday)}&withLaAssigns=true', { credentials: 'include', headers });
            if (!dRes.ok) return '';
            const dText = await dRes.text();
            return JSON.stringify({ name: st.nickName || 'Ученик', diary: dText });
          } catch (e) {
            return '';
          }
        })();
      ''';

      final raw = await _controller.runJavaScriptReturningResult(js);
      var str = raw.toString();
      if (str.startsWith('"') && str.endsWith('"')) {
        str = json.decode(str);
      }
      if (str.isNotEmpty && str.contains('"diary"')) {
        final parsed = json.decode(str);
        _completed = true;
        _pollTimer?.cancel();
        await SgoApi.saveSessionData(parsed['name'] ?? 'Ученик', parsed['diary'] ?? '');
        if (!mounted) return;
        HapticFeedback.mediumImpact();
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const PinScreen(isSetup: true)),
          (_) => false,
        );
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Вход через Госуслуги'),
        bottom: _isLoading
            ? const PreferredSize(preferredSize: Size.fromHeight(3), child: LinearProgressIndicator())
            : null,
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
