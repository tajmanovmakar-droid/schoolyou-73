import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'main.dart';
import 'sgo_api.dart';

class SgoBackgroundSync {
  static Future<bool> refreshDiary(BuildContext context, {String studentName = 'Ученик'}) async {
    final completer = Completer<bool>();
    late final WebViewController ctrl;
    bool finished = false;

    String targetUrl = themeCtrl.regionUrl;
    final p = 's' + 'g' + 'o' + '.';
    if (targetUrl.startsWith('https://') && !targetUrl.contains(p) && targetUrl.contains('cit73')) {
      targetUrl = targetUrl.replaceFirst('https://', 'https://' + p);
    }

    ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setUserAgent('Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36')
      ..addJavaScriptChannel(
        'YouSchoolSync',
        onMessageReceived: (msg) async {
          if (finished) return;
          try {
            final data = json.decode(msg.message);
            if (data['type'] == 'full' && data['body'] != null) {
              finished = true;
              await SgoApi.saveSessionData(studentName, data['body'].toString());
              final prefs = await SharedPreferences.getInstance();
              final now = DateTime.now();
              final stamp = '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
              await prefs.setString('last_sync_time', stamp);
              if (!completer.isCompleted) completer.complete(true);
            }
          } catch (_) {}
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) async {
            const js = '''
              (function() {
                if (window.__ysSyncHook) return;
                window.__ysSyncHook = true;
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
                        if (this.__ysUrl.includes('/webapi/student/diary?') && !window.__ysSyncBusy) {
                          window.__ysSyncBusy = true;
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
                          YouSchoolSync.postMessage(JSON.stringify({ type: 'full', body: JSON.stringify({ weekDays: unique }) }));
                        }
                      } catch (_) {}
                    });
                  }
                  return origSend.apply(this, arguments);
                };
              })();
            ''';
            await ctrl.runJavaScript(js);
          },
        ),
      )
      ..loadRequest(Uri.parse(targetUrl));

    final overlay = OverlayEntry(
      builder: (_) => Positioned(left: 0, top: 0, width: 1, height: 1, child: Opacity(opacity: 0.01, child: WebViewWidget(controller: ctrl))),
    );
    if (!context.mounted) return false;
    Overlay.of(context).insert(overlay);

    Future.delayed(const Duration(seconds: 12), () {
      if (!completer.isCompleted) completer.complete(false);
    });

    final ok = await completer.future;
    overlay.remove();
    return ok;
  }
}
