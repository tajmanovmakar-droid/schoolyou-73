import 'expressive_nav.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'main.dart';
import 'pin_screen.dart';
import 'sgo_api.dart';
import 'expressive_loader.dart';
import 'regions_data.dart';

void showRegionPickerSheet(BuildContext context, VoidCallback onChanged) {
  String query = '';
  final customCtrl = TextEditingController();
  showPixelSheet(
    context: context,
    isScrollControlled: true,
    
    
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final cs = Theme.of(ctx).colorScheme;
        final low = query.trim().toLowerCase();
        final filtered = allRussianRegions
            .where((r) => r.name.toLowerCase().contains(low) || r.code.contains(low))
            .toList();
        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.80,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
            child: Column(
              children: [
                const Text('Выберите регион России', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 10),
                TextField(
                  onChanged: (v) => setModal(() => query = v),
                  decoration: InputDecoration(
                    hintText: 'Поиск по коду (52, 73...) или названию',
                    prefixIcon: const Icon(Icons.search_rounded),
                    filled: true,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (_, i) {
                      final r = filtered[i];
                      final sel = r.code == themeCtrl.regionCode && r.url == themeCtrl.regionUrl;
                      return ListTile(
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        tileColor: sel ? cs.secondaryContainer : null,
                        leading: CircleAvatar(
                          backgroundColor: cs.primaryContainer,
                          child: Text(r.code, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: cs.onPrimaryContainer)),
                        ),
                        title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(r.url, style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant)),
                        trailing: sel ? Icon(Icons.check_circle_rounded, color: cs.primary) : null,
                        onTap: () async {
                          HapticFeedback.selectionClick();
                          await themeCtrl.setRegion(r);
                          onChanged();
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                      );
                    },
                  ),
                ),
                const Divider(),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: customCtrl,
                        decoration: InputDecoration(
                          hintText: 'Свой URL (например https://edu-74.ru)',
                          isDense: true,
                          filled: true,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: () async {
                        var u = customCtrl.text.trim();
                        if (u.isEmpty) return;
                        if (!u.startsWith('http')) u = 'https://$u';
                        await themeCtrl.setRegion(RegionInfo('РФ', 'Свой сервер', u));
                        onChanged();
                        if (ctx.mounted) Navigator.pop(ctx);
                      },
                      child: const Text('Ок'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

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
              const SizedBox(height: 12),
              const Text('YouSchool', style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900, letterSpacing: -1.2)),
              const SizedBox(height: 10),
              InkWell(
                onTap: () => showRegionPickerSheet(context, () => setState(() {})),
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(color: cs.secondaryContainer, borderRadius: BorderRadius.circular(24)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.location_on_rounded, size: 18, color: cs.onSecondaryContainer),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          '${themeCtrl.regionCode} • ${themeCtrl.regionName}',
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontWeight: FontWeight.w700, color: cs.onSecondaryContainer, fontSize: 13),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(Icons.expand_more_rounded, size: 18, color: cs.onSecondaryContainer),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              AnimatedBuilder(
                animation: _morphCtrl,
                builder: (_, __) => SizedBox(
                  width: 170,
                  height: 170,
                  child: CustomPaint(
                    painter: _SlowBlobPainter(color: cs.primaryContainer, phase: _morphCtrl.value * 2 * pi),
                    child: Center(child: Icon(Icons.school_rounded, size: 72, color: cs.onPrimaryContainer)),
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(color: cs.surfaceContainerLow, borderRadius: BorderRadius.circular(22)),
                child: Row(
                  children: [
                    Icon(Icons.verified_user_rounded, color: cs.primary, size: 26),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Вход абсолютно безопасен. Приложение не сохраняет пароли — вся авторизация и информация остаются в пределах официальных органов (ЕСИА).',
                        style: TextStyle(fontSize: 12, color: cs.onSurfaceVariant, height: 1.35),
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
              Text('Все регионы России • Электронный дневник Material Design 3', style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant.withOpacity(0.75))),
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
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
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
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setUserAgent('Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36')
      ..addJavaScriptChannel(
        'YouSchoolBridge',
        onMessageReceived: (msg) async {
          if (_completed) return;
          try {
            final data = json.decode(msg.message);
            if (data['type'] == 'init' && data['name'] != null) {
              _studentName = data['name'].toString();
              setState(() => _status = 'Профиль: $_studentName • Загружаем триместр...');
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
          onWebResourceError: (err) {
            if (err.isForMainFrame == true && !_completed) {
              final q = Uri.encodeComponent('электронный дневник ${themeCtrl.regionName} вход госуслуги');
              _controller.loadRequest(Uri.parse('https://ya.ru'));
            }
          },
          onPageFinished: (_) async {
            setState(() => _isLoading = false);
            await _injectSniffer();
          },
        ),
      )
      ..loadRequest(Uri.parse(() {
        final p = 's' + 'g' + 'o' + '.';
        var u = themeCtrl.regionUrl;
        if (u.startsWith('https://') && !u.contains(p) && (u.contains('cit73') || u.contains('nso.') || u.contains('edu-74') || u.contains('egov66') || u.contains('rso23') || u.contains('edu32') || u.contains('volganet') || u.contains('edu35') || u.contains('zabedu') || u.contains('iv-edu') || u.contains('irkutsk') || u.contains('admoblkaluga') || u.contains('kamchatka') || u.contains('43edu') || u.contains('eduportal44') || u.contains('krsnet') || u.contains('don45') || u.contains('rkursk') || u.contains('magadan') || u.contains('edumurman') || u.contains('omsk.edu') || u.contains('edu.orb') || u.contains('orel-edu') || u.contains('edu-penza') || u.contains('prim-edu') || u.contains('rostobr') || u.contains('ryazangov') || u.contains('saratov.gov') || u.contains('admsakhalin') || u.contains('admin-smolensk') || u.contains('stavminobr') || u.contains('tambov.gov') || u.contains('tvobr') || u.contains('tomedu') || u.contains('tularegion') || u.contains('udmr') || u.contains('khb') || u.contains('yanao') || u.contains('yarcloud'))) {
          u = u.replaceFirst('https://', 'https://' + p);
        }
        return u;
      }()));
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
              for (const [k, v] of Object.entries(origHeaders)) x.setRequestHeader(k, v);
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
                  const weeks = [];
                  const now = new Date();
                  const day = now.getDay() || 7;
                  const monday = new Date(now.getFullYear(), now.getMonth(), now.getDate() - day + 1);
                  const fmt = d => d.getFullYear() + '-' + String(d.getMonth() + 1).padStart(2, '0') + '-' + String(d.getDate()).padStart(2, '0');
                  for (let offset = -4; offset <= 2; offset++) {
                    const ws = new Date(monday);
                    ws.setDate(monday.getDate() + offset * 7);
                    const we = new Date(ws);
                    we.setDate(ws.getDate() + 6);
                    weeks.push([fmt(ws), fmt(we)]);
                  }
                  const responses = await Promise.all(weeks.map(w => sendClone(this.__ysUrl, this.__ysHdrs, w[0], w[1])));
                  let allDays = (firstJson && firstJson.weekDays) ? [...firstJson.weekDays] : [];
                  for (const r of responses) if (r && r.weekDays) allDays = allDays.concat(r.weekDays);
                  const seen = new Set();
                  const unique = [];
                  for (const d of allDays) {
                    if (d && d.date && !seen.has(d.date)) { seen.add(d.date); unique.push(d); }
                  }
                  unique.sort((a, b) => a.date.localeCompare(b.date));
                  YouSchoolBridge.postMessage(JSON.stringify({ type: 'full', body: JSON.stringify({ weekDays: unique }) }));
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
          IconButton(onPressed: () => _controller.reload(), icon: const Icon(Icons.refresh_rounded)),
        ],
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Регион ${themeCtrl.regionCode} • Госуслуги', style: const TextStyle(fontSize: 16)),
            Text(_status, style: const TextStyle(fontSize: 11)),
          ],
        ),
        bottom: _isLoading ? const PreferredSize(preferredSize: Size.fromHeight(3), child: LinearProgressIndicator()) : null,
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
