import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'home_screen.dart';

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
        Navigator.pushReplacement(context, PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 520),
          pageBuilder: (_, __, ___) => const HomeScreen(),
          transitionsBuilder: (_, anim, __, child) {
            final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(scale: Tween<double>(begin: 0.93, end: 1.0).animate(curved), child: child),
            );
          },
        ));
      } else {
        final saved = prefs.getString('user_pin');
        if (_pin == saved) {
          HapticFeedback.mediumImpact();
          if (!mounted) return;
          Navigator.pushReplacement(context, PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 520),
          pageBuilder: (_, __, ___) => const HomeScreen(),
          transitionsBuilder: (_, anim, __, child) {
            final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(scale: Tween<double>(begin: 0.93, end: 1.0).animate(curved), child: child),
            );
          },
        ));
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
      ['', '0', '<']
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
                        if (key == '<') {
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
                          child: key == '<'
                              ? const Icon(Icons.backspace_outlined, size: 26)
                              : Text(key, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600)),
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
