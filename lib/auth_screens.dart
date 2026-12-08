import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'sgo_api.dart';
import 'home_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  int _cid = 2;
  int _sid = 73;
  int _sft = 2;

  List<dynamic> _provinces = [];
  List<dynamic> _cities = [];
  List<dynamic> _schools = [];

  Map<String, dynamic>? _selectedProvince;
  Map<String, dynamic>? _selectedCity;
  Map<String, dynamic>? _selectedSchool;

  bool _loading = true;
  bool _loadingCities = false;
  bool _loadingSchools = false;
  bool _submitting = false;

  final _loginCtrl = TextEditingController();
  final _passCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _initForm();
  }

  Future<void> _initForm() async {
    try {
      final data = await SgoApi.getInitialForm();
      setState(() {
        _cid = data['cid'] ?? 2;
        _sid = data['sid'] ?? 73;
        _sft = data['sft'] ?? 2;
        _provinces = data['provinces'] ?? [];
        _cities = data['cities'] ?? [];
        _schools = data['schools'] ?? [];
        final defPid = data['pid'];
        _selectedProvince = _provinces.firstWhere((p) => p['id'] == defPid, orElse: () => _provinces.isNotEmpty ? _provinces.first : null);
        _selectedCity = _cities.isNotEmpty ? _cities.first : null;
        _selectedSchool = _schools.isNotEmpty ? _schools.first : null;
        _loading = false;
      });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  Future<void> _onSelectProvince(Map<String, dynamic> prov) async {
    setState(() {
      _selectedProvince = prov;
      _selectedCity = null;
      _selectedSchool = null;
      _cities = [];
      _schools = [];
      _loadingCities = true;
    });
    final cities = await SgoApi.getFormItems(
      lastName: 'pid',
      cid: _cid,
      sid: _sid,
      pid: prov['id'],
      cn: 51,
      sft: _sft,
      scid: 1,
    );
    setState(() {
      _cities = cities;
      _loadingCities = false;
    });
    if (_cities.isNotEmpty) {
      await _onSelectCity(_cities.first);
    }
  }

  Future<void> _onSelectCity(Map<String, dynamic> city) async {
    setState(() {
      _selectedCity = city;
      _selectedSchool = null;
      _schools = [];
      _loadingSchools = true;
    });
    final schools = await SgoApi.getFormItems(
      lastName: 'cn',
      cid: _cid,
      sid: _sid,
      pid: _selectedProvince?['id'] ?? 358,
      cn: city['id'],
      sft: _sft,
      scid: 1,
    );
    setState(() {
      _schools = schools;
      _selectedSchool = _schools.isNotEmpty ? _schools.first : null;
      _loadingSchools = false;
    });
  }

  Future<void> _handleLogin() async {
    if (_selectedSchool == null || _loginCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Выберите школу и введите логин')));
      return;
    }
    setState(() => _submitting = true);
    HapticFeedback.mediumImpact();

    final error = await SgoApi.login(
      cid: _cid,
      sid: _sid,
      pid: _selectedProvince!['id'],
      cn: _selectedCity!['id'],
      sft: _sft,
      scid: _selectedSchool!['id'],
      username: _loginCtrl.text.trim(),
      password: _passCtrl.text,
    );

    setState(() => _submitting = false);
    if (!mounted) return;

    if (error == null) {
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const PinScreen(isSetup: true)));
    } else {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: Theme.of(context).colorScheme.error, content: Text(error)),
      );
    }
  }

  void _openPicker({required String title, required List<dynamic> items, required Function(dynamic) onSelect}) {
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
            final filtered = items.where((i) => i['name'].toString().toLowerCase().replaceAll('ё', 'е').contains(q)).toList();

            return Padding(
              padding: EdgeInsets.only(left: 20, right: 20, bottom: MediaQuery.of(ctx).viewInsets.bottom + 16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  TextField(
                    decoration: InputDecoration(
                      hintText: 'Поиск...',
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
                    Text('Ульяновская область • Реальный вход', style: TextStyle(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 22),
                    _pickerTile(
                      cs: cs,
                      label: 'Район / Городской округ',
                      value: _selectedProvince?['name'] ?? 'Выберите район',
                      onTap: () => _openPicker(
                        title: 'Выберите район',
                        items: _provinces,
                        onSelect: (p) => _onSelectProvince(p),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _pickerTile(
                      cs: cs,
                      label: 'Населённый пункт',
                      value: _loadingCities ? 'Загрузка посёлков...' : (_selectedCity?['name'] ?? 'Выберите населённый пункт'),
                      onTap: () => _openPicker(
                        title: 'Населённый пункт',
                        items: _cities,
                        onSelect: (c) => _onSelectCity(c),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _pickerTile(
                      cs: cs,
                      label: 'Школа',
                      value: _loadingSchools ? 'Загрузка школ...' : (_selectedSchool?['name'] ?? 'Выберите школу'),
                      onTap: () => _openPicker(
                        title: 'Выберите школу',
                        items: _schools,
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
                    const SizedBox(height: 10),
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
                    const SizedBox(height: 22),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(double.infinity, 58),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
                      ),
                      onPressed: _submitting ? null : _handleLogin,
                      child: _submitting
                          ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5))
                          : const Text('Войти в дневник', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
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
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        decoration: BoxDecoration(color: cs.surfaceContainerHighest.withOpacity(0.55), borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(fontSize: 12, color: cs.primary, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(value, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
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
