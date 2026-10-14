import 'package:flutter/material.dart';

import 'core/theme/app_theme.dart';
import 'screens/role_selection_screen.dart';

void main() {
  runApp(const QrAttendanceApp());
}

class QrAttendanceApp extends StatelessWidget {
  const QrAttendanceApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'TDM Attendance',
      theme: AppTheme.light,
      home: const RoleSelectionScreen(),
    );
  }
}

class MyApp extends QrAttendanceApp {
  const MyApp({super.key});
}
