import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';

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
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(double.infinity, 60), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28))),
                onPressed: () async {
                  await WebViewCookieManager().clearCookies();
                  if (!context.mounted) return;
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const EsiaWebViewScreen()));
                },
                icon: const Icon(Icons.login_rounded),
                label: const Text('Войти и перехватить API оценок', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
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
  final List<String> _capturedUrls = [];

  @override
  void initState() {
    super.initState();
    final url = 'https://' + 'sgo.' + 'cit73.ru/authorize/login';
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..addJavaScriptChannel(
        'YouSchoolBridge',
        onMessageReceived: (msg) {
          setState(() {
            if (!_capturedUrls.contains(msg.message)) {
              _capturedUrls.insert(0, msg.message);
            }
          });
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) async {
            await _controller.runJavaScript('''
              (function() {
                if (window.__spy) return;
                window.__spy = true;
                const origOpen = XMLHttpRequest.prototype.open;
                XMLHttpRequest.prototype.open = function(m, u) {
                  if (u && u.toString().includes('/webapi/')) {
                    YouSchoolBridge.postMessage(m + ' ' + u.toString());
                  }
                  return origOpen.apply(this, arguments);
                };
                const origFetch = window.fetch;
                window.fetch = function() {
                  const u = (arguments[0] && arguments[0].url) ? arguments[0].url : arguments[0].toString();
                  if (u && u.includes('/webapi/')) {
                    YouSchoolBridge.postMessage('FETCH ' + u);
                  }
                  return origFetch.apply(this, arguments);
                };
              })();
            ''');
          },
        ),
      )
      ..loadRequest(Uri.parse(url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Поймано API: ${_capturedUrls.length}', style: const TextStyle(fontSize: 16)),
        actions: [
          IconButton(
            onPressed: () {
              Clipboard.setData(ClipboardData(text: _capturedUrls.join('\n')));
              ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Все пойманные URL скопированы!')));
            },
            icon: const Icon(Icons.copy_all_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_capturedUrls.isNotEmpty)
            Container(
              height: 130,
              color: Colors.black87,
              padding: const EdgeInsets.all(8),
              child: ListView(
                children: _capturedUrls
                    .map((u) => Text(u, style: const TextStyle(color: Colors.greenAccent, fontSize: 11, fontFamily: 'monospace')))
                    .toList(),
              ),
            ),
          Expanded(child: WebViewWidget(controller: _controller)),
        ],
      ),
    );
  }
}
