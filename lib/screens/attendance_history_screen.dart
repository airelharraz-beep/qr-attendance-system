import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme/app_theme.dart';
import '../database/database_helper.dart';
import '../models/attendance.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  final _databaseHelper = DatabaseHelper.instance;
  List<Attendance> _records = [];
  bool _isLoading = true;
  bool _isSearching = false;
  String? _errorMessage;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_handleSearchChanged);
    _loadAttendance();
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_handleSearchChanged)
      ..dispose();
    super.dispose();
  }

  void _handleSearchChanged() {
    setState(() => _searchQuery = _searchController.text.trim().toLowerCase());
  }

  List<Attendance> get _visibleRecords {
    if (_searchQuery.isEmpty) {
      return _records;
    }

    return _records.where((record) {
      return record.fullName.toLowerCase().contains(_searchQuery) ||
          record.employeeId.toLowerCase().contains(_searchQuery) ||
          record.department.toLowerCase().contains(_searchQuery);
    }).toList();
  }

  Future<void> _loadAttendance() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final records = await _databaseHelper.getAllAttendance();
      records.sort(_compareNewestFirst);

      if (!mounted) {
        return;
      }

      setState(() {
        _records = records;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load attendance records.';
      });
    }
  }

  int _compareNewestFirst(Attendance first, Attendance second) {
    final firstDateTime = DateTime.tryParse('${first.date} ${first.time}');
    final secondDateTime = DateTime.tryParse('${second.date} ${second.time}');

    if (firstDateTime != null && secondDateTime != null) {
      return secondDateTime.compareTo(firstDateTime);
    }

    final dateComparison = second.date.compareTo(first.date);
    if (dateComparison != 0) {
      return dateComparison;
    }

    return second.time.compareTo(first.time);
  }

  Future<void> _confirmDelete(Attendance attendance) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Delete attendance record?'),
          content: Text(
            'Remove the attendance record for ${attendance.fullName} on ${attendance.date}?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true || attendance.id == null) {
      return;
    }

    await _databaseHelper.deleteAttendance(attendance.id!);
    await _loadAttendance();

    if (!mounted) {
      return;
    }

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Attendance record deleted.')));
  }

  Future<void> _confirmClearHistory() async {
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Clear Attendance History?'),
        content: const Text(
          'This will permanently remove all attendance records from this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear History'),
          ),
        ],
      ),
    );

    if (shouldClear != true) return;
    await _databaseHelper.clearAttendanceHistory();
    await _loadAttendance();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Attendance history cleared.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: AppTheme.ink),
                decoration: const InputDecoration(
                  hintText: 'Search employee or ID',
                  border: InputBorder.none,
                ),
              )
            : const Text('Attendance History'),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) {
                  _searchController.clear();
                }
              });
            },
            tooltip: _isSearching ? 'Close search' : 'Search records',
            icon: Icon(_isSearching ? Icons.close : Icons.search),
          ),
          TextButton.icon(
            onPressed: _isLoading ? null : _confirmClearHistory,
            icon: const Icon(Icons.delete_sweep_outlined),
            label: const Text('Clear History'),
          ),
          IconButton(
            onPressed: _isLoading ? null : _loadAttendance,
            tooltip: 'Refresh attendance',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_errorMessage != null) {
      return _MessageState(
        message: _errorMessage!,
        actionLabel: 'Try again',
        onAction: _loadAttendance,
      );
    }

    if (_records.isEmpty) {
      return const _MessageState(
        icon: Icons.event_busy_outlined,
        message: 'No attendance records yet.',
      );
    }

    if (_visibleRecords.isEmpty) {
      return const _MessageState(
        icon: Icons.search_off_rounded,
        message: 'No records match your search.',
      );
    }

    return RefreshIndicator(
      onRefresh: _loadAttendance,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        itemCount: _visibleRecords.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final attendance = _visibleRecords[index];
          return _AttendanceCard(
            attendance: attendance,
            onDelete: () => _confirmDelete(attendance),
          );
        },
      ),
    );
  }
}

class _AttendanceCard extends StatelessWidget {
  const _AttendanceCard({required this.attendance, required this.onDelete});

  final Attendance attendance;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initials = attendance.fullName.trim().isEmpty
        ? '?'
        : attendance.fullName.trim()[0].toUpperCase();

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 22,
                  backgroundColor: AppTheme.primary.withValues(alpha: 0.1),
                  child: Text(
                    initials,
                    style: const TextStyle(
                      color: AppTheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    attendance.fullName,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _StatusBadge(eventType: attendance.eventType),
                PopupMenuButton<String>(
                  tooltip: 'Record actions',
                  onSelected: (value) {
                    if (value == 'delete') {
                      onDelete();
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem<String>(
                      value: 'delete',
                      child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(Icons.delete_outline),
                        title: Text('Delete'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(left: 56),
              child: Text(
                'Employee ID: ${attendance.employeeId}',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 56, top: 4),
              child: Text(
                'Department: ${attendance.department}',
                style: theme.textTheme.bodyMedium,
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 56, top: 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 16,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(_formatDate(attendance.date)),
                  const SizedBox(width: 16),
                  const Icon(
                    Icons.schedule_outlined,
                    size: 16,
                    color: AppTheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(_formatTime(attendance.time)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.eventType});

  final String eventType;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: eventType == 'CHECK IN'
            ? AppTheme.softGreen
            : const Color(0xFFFFEEE0),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        child: Text(
          eventType,
          style: TextStyle(
            color: eventType == 'CHECK IN'
                ? AppTheme.success
                : AppTheme.checkOut,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

String _formatDate(String value) {
  final date = DateTime.tryParse(value);
  return date == null ? value : DateFormat('d MMMM yyyy').format(date);
}

String _formatTime(String value) {
  final dateTime = DateTime.tryParse('2000-01-01 $value');
  return dateTime == null ? value : DateFormat('hh:mm a').format(dateTime);
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.message,
    this.icon = Icons.info_outline,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
