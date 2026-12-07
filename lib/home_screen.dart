import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animations/animations.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pages = [
      _buildDashboard(cs),
      const Center(child: Text('Полное расписание')),
      const Center(child: Text('Калькулятор оценок')),
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('SchoolYou 73', style: TextStyle(fontWeight: FontWeight.bold))),
      body: PageTransitionSwitcher(
        duration: const Duration(milliseconds: 350),
        transitionBuilder: (child, anim, secAnim) => FadeThroughTransition(animation: anim, secondaryAnimation: secAnim, child: child),
        child: pages[_tabIndex],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (i) {
          HapticFeedback.selectionClick();
          setState(() => _tabIndex = i);
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard_rounded), label: 'Сегодня'),
          NavigationDestination(icon: Icon(Icons.calendar_today_outlined), selectedIcon: Icon(Icons.calendar_today_rounded), label: 'Дневник'),
          NavigationDestination(icon: Icon(Icons.calculate_outlined), selectedIcon: Icon(Icons.calculate_rounded), label: 'Оценки'),
        ],
      ),
    );
  }

  Widget _buildDashboard(ColorScheme cs) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: cs.secondaryContainer,
            borderRadius: BorderRadius.circular(28),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Сейчас идет • Каб. 304', style: TextStyle(color: cs.onSecondaryContainer, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              Text('Алгебра', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: cs.onSecondaryContainer)),
              const SizedBox(height: 12),
              LinearProgressIndicator(value: 0.65, borderRadius: BorderRadius.circular(8)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OpenContainer(
          transitionDuration: const Duration(milliseconds: 500),
          closedColor: cs.surfaceContainerLow,
          closedElevation: 0,
          closedShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
          openBuilder: (context, _) => Scaffold(
            appBar: AppBar(title: const Text('Физика • ДЗ')),
            body: const Padding(
              padding: EdgeInsets.all(24),
              child: Text('Параграф 18, задачи № 142–145 в рабочей тетради.', style: TextStyle(fontSize: 18)),
            ),
          ),
          closedBuilder: (context, open) => ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            leading: CircleAvatar(backgroundColor: cs.primaryContainer, child: Icon(Icons.bolt_rounded, color: cs.onPrimaryContainer)),
            title: const Text('Физика', style: TextStyle(fontWeight: FontWeight.bold)),
            subtitle: const Text('Нажми, чтобы раскрыть ДЗ (морфинг)'),
            trailing: const Icon(Icons.chevron_right_rounded),
            onTap: open,
          ),
        ),
      ],
    );
  }
}
