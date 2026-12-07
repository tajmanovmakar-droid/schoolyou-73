import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:animations/animations.dart';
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
  int? _selectedCityId;
  int? _selectedSchoolId;
  bool _isLoading = true;
  bool _obscurePassword = true;

  final _loginController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchRegionData();
  }

  Future<void> _fetchRegionData() async {
    try {
      final res = await http.get(Uri.parse('$_host/webapi/prepareloginform'));
      if (res.statusCode == 200) {
        final data = json.decode(utf8.decode(res.bodyBytes));
        setState(() {
          _cities = data['cities'] ?? [];
          _schools = data['schools'] ?? [];
          if (_cities.isNotEmpty) {
            _selectedCityId = _cities.first['id'];
            final filtered = _filteredSchools;
            if (filtered.isNotEmpty) _selectedSchoolId = filtered.first['id'];
          }
          _isLoading = false;
        });
      }
    } catch (_) {
      setState(() => _isLoading = false);
    }
  }

  List<dynamic> get _filteredSchools =>
      _schools.where((s) => s['cid'] == _selectedCityId).toList();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cs.primaryContainer,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Icon(Icons.school_rounded, size: 36, color: cs.onPrimaryContainer),
                    ),
                    const SizedBox(height: 20),
                    Text('SchoolYou 73', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                    Text('Ульяновская область • Material You', style: TextStyle(color: cs.onSurfaceVariant)),
                    const SizedBox(height: 28),
                    DropdownButtonFormField<int>(
                      value: _selectedCityId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Населенный пункт',
                        filled: true,
                        fillColor: cs.surfaceContainerHighest.withOpacity(0.5),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                      ),
                      items: _cities.map((c) => DropdownMenuItem<int>(value: c['id'], child: Text(c['name'], overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (val) {
                        HapticFeedback.selectionClick();
                        setState(() {
                          _selectedCityId = val;
                          final list = _filteredSchools;
                          _selectedSchoolId = list.isNotEmpty ? list.first['id'] : null;
                        });
                      },
                    ),
                    const SizedBox(height: 14),
                    DropdownButtonFormField<int>(
                      value: _selectedSchoolId,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: 'Школа',
                        filled: true,
                        fillColor: cs.surfaceContainerHighest.withOpacity(0.5),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                      ),
                      items: _filteredSchools.map((s) => DropdownMenuItem<int>(value: s['id'], child: Text(s['name'], overflow: TextOverflow.ellipsis))).toList(),
                      onChanged: (val) {
                        HapticFeedback.selectionClick();
                        setState(() => _selectedSchoolId = val);
                      },
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _loginController,
                      decoration: InputDecoration(
                        labelText: 'Логин',
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                        filled: true,
                        fillColor: cs.surfaceContainerHighest.withOpacity(0.5),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      decoration: InputDecoration(
                        labelText: 'Пароль',
                        prefixIcon: const Icon(Icons.lock_outline_rounded),
                        suffixIcon: IconButton(
                          icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                        ),
                        filled: true,
                        fillColor: cs.surfaceContainerHighest.withOpacity(0.5),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 28),
                    OpenContainer(
                      transitionDuration: const Duration(milliseconds: 550),
                      transitionType: ContainerTransitionType.fadeThrough,
                      closedColor: cs.primary,
                      closedElevation: 0,
                      closedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      openBuilder: (context, _) => const HomeScreen(),
                      closedBuilder: (context, openContainer) => InkWell(
                        onTap: () {
                          HapticFeedback.mediumImpact();
                          openContainer();
                        },
                        child: SizedBox(
                          height: 58,
                          width: double.infinity,
                          child: Center(
                            child: Text('Войти в дневник', style: TextStyle(color: cs.onPrimary, fontSize: 16, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
