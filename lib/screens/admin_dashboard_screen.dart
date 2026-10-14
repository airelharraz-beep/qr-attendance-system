import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../services/excel_service.dart';
import 'attendance_history_screen.dart';
import 'qr_scanner_screen.dart';

class AdminDashboardScreen extends StatefulWidget {
  const AdminDashboardScreen({super.key});

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> {
  final _excelService = ExcelService();
  final _programTitleController = TextEditingController();
  bool _isExporting = false;

  @override
  void dispose() {
    _programTitleController.dispose();
    super.dispose();
  }

  void _scanEmployeeQr() {
    final programTitle = _programTitleController.text.trim();
    if (programTitle.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a program title before scanning.')),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => QrScannerScreen(programTitle: programTitle),
      ),
    );
  }

  Future<void> _exportReport() async {
    setState(() => _isExporting = true);

    try {
      final file = await _excelService.exportAttendanceReport(
        programTitle: _programTitleController.text.trim(),
      );
      await _excelService.shareAttendanceReport(file);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Report ready: ${file.uri.pathSegments.last}'),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to export attendance report.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
              child: const Icon(
                Icons.admin_panel_settings_outlined,
                color: AppTheme.primary,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            _DashboardHeader(),
            const SizedBox(height: 22),
            Text(
              'Program Title | Date',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppTheme.ink,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _programTitleController,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'e.g. TDM Safety Awareness Program 2026',
                prefixIcon: Icon(Icons.event_outlined),
              ),
              onSubmitted: (_) => _scanEmployeeQr(),
            ),
            const SizedBox(height: 18),
            _DashboardAction(
              icon: Icons.qr_code_scanner,
              label: 'Start Attendance',
              color: AppTheme.primary,
              onPressed: _scanEmployeeQr,
              prominent: true,
            ),
            const SizedBox(height: 14),
            _DashboardAction(
              icon: Icons.history_rounded,
              label: 'Attendance History',
              color: AppTheme.accent,
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const AttendanceHistoryScreen(),
                  ),
                );
              },
            ),
            const SizedBox(height: 14),
            _DashboardAction(
              icon: Icons.file_download_outlined,
              label: 'Export Excel Report',
              color: AppTheme.success,
              onPressed: _isExporting ? null : _exportReport,
              trailing: _isExporting
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.deepGreen, AppTheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(26),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.waving_hand_outlined,
            color: AppTheme.onPrimaryMuted,
            size: 26,
          ),
          SizedBox(height: 16),
          Text(
            'Welcome, Admin',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Keep today\'s attendance accurate and on track.',
            style: TextStyle(color: AppTheme.onPrimaryMuted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _DashboardAction extends StatelessWidget {
  const _DashboardAction({
    required this.icon,
    required this.label,
    required this.color,
    required this.onPressed,
    this.trailing,
    this.prominent = false,
  });

  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback? onPressed;
  final Widget? trailing;
  final bool prominent;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: prominent ? color : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: prominent ? color : AppTheme.border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1416804B),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: prominent
                      ? Colors.white.withValues(alpha: 0.16)
                      : color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Icon(
                  icon,
                  color: prominent ? Colors.white : color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: prominent ? Colors.white : AppTheme.ink,
                        fontSize: 17,
                      ),
                    ),
                  ],
                ),
              ),
              ?trailing,
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 16,
                color: prominent ? Colors.white : color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
