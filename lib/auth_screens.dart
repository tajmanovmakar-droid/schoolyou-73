import 'pin_screen.dart';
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
      lastName: 'sft',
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
