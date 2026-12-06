import 'package:flutter/material.dart';

import '../l10n/strings.dart';
import 'attendance_screen.dart';
import 'home_screen.dart';
import 'reports_screen.dart';
import 'students_screen.dart';
import 'tests_screen.dart';

class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _i = 0;

  void _go(int i) => setState(() => _i = i);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _i,
        children: [
          HomeScreen(onGo: _go),
          const AttendanceScreen(),
          const TestsScreen(),
          const ReportsScreen(),
          const StudentsScreen(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        height: 68,
        onDestinationSelected: _go,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.dashboard_outlined),
            selectedIcon: const Icon(Icons.dashboard_rounded),
            label: S.t('Home', 'ہوم'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.fact_check_outlined),
            selectedIcon: const Icon(Icons.fact_check_rounded),
            label: S.t('Attendance', 'حاضری'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.edit_note_outlined),
            selectedIcon: const Icon(Icons.edit_note_rounded),
            label: S.t('Tests', 'ٹیسٹ'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.insights_outlined),
            selectedIcon: const Icon(Icons.insights_rounded),
            label: S.t('Reports', 'رپورٹس'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.groups_outlined),
            selectedIcon: const Icon(Icons.groups_rounded),
            label: S.t('Students', 'طلبہ'),
          ),
        ],
      ),
    );
  }
}
