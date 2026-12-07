import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final String _host = 'https://' + 'sgo.' + 'cit73.ru';
  List<dynamic> _cities = [];
  List<dynamic> _schools = [];
  Map<String, dynamic>? _selectedCity;
  Map<String, dynamic>? _selectedSchool;
  bool _loading = true;
  final _loginCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadRegion();
  }

  Future<void> _loadRegion() async {
    try {
      final client = HttpClient()..badCertificateCallback = (cert, host, port) => true;
      final req = await client.getUrl(Uri.parse('$_host/webapi/prepareloginform'));
      final res = await req.close().timeout(const Duration(seconds: 8));
      final body = await res.transform(utf8.decoder).join();
      final data = json.decode(body);
      final cities = data['cities'] ?? [];
      final schools = data['schools'] ?? [];
      if (cities.isNotEmpty) {
        setState(() {
          _cities = cities;
          _schools = schools;
          _selectedCity = _cities.first;
          final list = _schools.where((s) => s['cid'] == _selectedCity!['id']).toList();
          if (list.isNotEmpty) _selectedSchool = list.first;
          _loading = false;
        });
        return;
      }
    } catch (_) {}

    setState(() {
      _cities = [
        {'id': 1, 'name': 'Мелекесский район'},
        {'id': 2, 'name': 'Ульяновск, г.'},
        {'id': 3, 'name': 'Димитровград, г.'},
      ];
      _schools = [
        {'id': 101, 'cid': 1, 'name': 'МОУ «Новоселковская СШ» (п. Новосёлки)'},
        {'id': 102, 'cid': 1, 'name': 'МОУ «Новомайнская СШ»'},
        {'id': 103, 'cid': 1, 'name': 'МОУ «Мулловская СШ»'},
        {'id': 201, 'cid': 2, 'name': 'МБОУ «Губернаторский лицей № 100»'},
        {'id': 301, 'cid': 3, 'name': 'МБОУ «Многопрофильный лицей г. Димитровграда»'},
      ];
      _selectedCity = _cities.first;
      _selectedSchool = _schools.first;
      _loading = false;
    });
  }

  void _openPicker({required String title, required List<dynamic> items, required Function(dynamic) onSelect, bool isCity = false}) {
    HapticFeedback.lightImpact();
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (ctx) {
        String query = '';
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final q = query.toLowerCase().replaceAll('ё', 'е');
            final filtered = items.where((i) {
              final name = i['name'].toString().toLowerCase().replaceAll('ё', 'е');
              if (name.contains(q)) return true;
              if (isCity && q.isNotEmpty) {
                return _schools.any((s) => s['cid'] == i['id'] && s['name'].toString().toLowerCase().replaceAll('ё', 'е').contains(q));
              }
              return false;
            }).toList();

            return Padding(
              padding: EdgeInsets.only(left: 20, right: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: InputDecoration(
                      hintText: isCity ? 'Район, город или посёлок...' : 'Название школы...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                    ),
                    onChanged: (v) => setModalState(() => query = v),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 320,
                    child: ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (_, idx) {
                        final item = filtered[idx];
                        return ListTile(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          title: Text(item['name']),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            onSelect(item);
                            Navigator.pop(ctx);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(color: cs.primaryContainer, borderRadius: BorderRadius.circular(22)),
                      child: Icon(Icons.school_rounded, size: 34, color: cs.onPrimaryContainer),
                    ),
                    const SizedBox(height: 18),
                    const Text('SchoolYou 73', style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
                    Text('Ульяновская область • Вход в систему', style: TextStyle(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 24),
                    _pickerTile(
                      cs: cs,
                      label: 'Населенный пункт / Район',
                      value: _selectedCity?['name'] ?? 'Выберите город/район',
                      onTap: () => _openPicker(
                        title: 'Населенный пункт / Район',
                        items: _cities,
                        isCity: true,
                        onSelect: (c) {
                          setState(() {
                            _selectedCity = c;
                            final list = _schools.where((s) => s['cid'] == c['id']).toList();
                            _selectedSchool = list.isNotEmpty ? list.first : null;
                          });
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    _pickerTile(
                      cs: cs,
                      label: 'Школа',
                      value: _selectedSchool?['name'] ?? 'Выберите школу',
                      onTap: () => _openPicker(
                        title: 'Выберите школу',
                        items: _schools.where((s) => s['cid'] == _selectedCity?['id']).toList(),
                        onSelect: (s) => setState(() => _selectedSchool = s),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _loginCtrl,
                      decoration: InputDecoration(
                        labelText: 'Логин',
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                        filled: true,
                        fillColor: cs.surfaceContainerHighest.withOpacity(0.5),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _passCtrl,
                      obscureText: true,
                      decoration: InputDecoration(
                        labelText: 'Пароль',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        filled: true,
                        fillColor: cs.surfaceContainerHighest.withOpacity(0.5),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 58),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                      ),
                      onPressed: () {
                        HapticFeedback.mediumImpact();
                        Navigator.pushReplacement(
                          context,
                          MaterialPageRoute(builder: (_) => const PinScreen(isSetup: true)),
                        );
                      },
                      icon: const Icon(Icons.arrow_forward_rounded),
                      label: const Text('Продолжить', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _pickerTile({required ColorScheme cs, required String label, required String value, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        decoration: BoxDecoration(color: cs.surfaceContainerHighest.withOpacity(0.55), borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                ],
              ),
            ),
            const Icon(Icons.expand_more_rounded),
          ],
        ),
      ),
    );
  }
}

class PinScreen extends StatefulWidget {
  final bool isSetup;
  const PinScreen({super.key, required this.isSetup});

  @override
  State<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends State<PinScreen> {
  String _pin = '';
  String _error = '';

  void _onKey(String digit) async {
    if (_pin.length >= 4) return;
    HapticFeedback.lightImpact();
    setState(() {
      _pin += digit;
      _error = '';
    });

    if (_pin.length == 4) {
      final prefs = await SharedPreferences.getInstance();
      if (widget.isSetup) {
        await prefs.setString('user_pin', _pin);
        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
      } else {
        final saved = prefs.getString('user_pin');
        if (_pin == saved) {
          HapticFeedback.mediumImpact();
          if (!mounted) return;
          Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const HomeScreen()));
        } else {
          HapticFeedback.heavyImpact();
          setState(() {
            _pin = '';
            _error = 'Неверный пин-код';
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rows = [
      ['1', '2', '3'],
      ['4', '5', '6'],
      ['7', '8', '9'],
      ['', '0', '⌫']
    ];
    return Scaffold(
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_person_rounded, size: 44, color: cs.primary),
            const SizedBox(height: 16),
            Text(
              widget.isSetup ? 'Придумайте пин-код' : 'Введите пин-код',
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _error.isNotEmpty ? _error : 'Для быстрого входа в SchoolYou 73',
              style: TextStyle(color: _error.isNotEmpty ? cs.error : cs.onSurfaceVariant),
            ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                final filled = i < _pin.length;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutBack,
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: filled ? 20 : 16,
                  height: filled ? 20 : 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? cs.primary : cs.surfaceContainerHighest,
                  ),
                );
              }),
            ),
            const SizedBox(height: 40),
            for (var row in rows)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: row.map((key) {
                    if (key.isEmpty) return const SizedBox(width: 76, height: 76);
                    return InkWell(
                      onTap: () {
                        if (key == '⌫') {
                          if (_pin.isNotEmpty) setState(() => _pin = _pin.substring(0, _pin.length - 1));
                        } else {
                          _onKey(key);
                        }
                      },
                      borderRadius: BorderRadius.circular(38),
                      child: Container(
                        width: 76,
                        height: 76,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: cs.surfaceContainerLow),
                        child: Center(
                          child: Text(key, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
