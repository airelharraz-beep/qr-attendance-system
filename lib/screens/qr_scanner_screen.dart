import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../core/theme/app_theme.dart';
import '../database/database_helper.dart';
import '../models/attendance.dart';
import '../models/employee.dart';

class QrScannerScreen extends StatefulWidget {
  const QrScannerScreen({super.key, required this.programTitle});

  final String programTitle;

  @override
  State<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends State<QrScannerScreen>
    with SingleTickerProviderStateMixin {
  final _controller = MobileScannerController();
  late final AnimationController _scanAnimationController;
  bool _isProcessing = false;
  bool _isUsingFrontCamera = false;
  bool _isTorchOn = false;
  String? _errorMessage;
  String? _lastEmployeeId;
  DateTime? _lastScanAt;

  @override
  void initState() {
    super.initState();
    _scanAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat();
  }

  @override
  void dispose() {
    _scanAnimationController.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleDetection(BarcodeCapture capture) async {
    if (_isProcessing) {
      return;
    }

    final rawValue = capture.barcodes
        .map((barcode) => barcode.rawValue)
        .whereType<String>()
        .firstWhere((value) => value.trim().isNotEmpty, orElse: () => '');

    if (rawValue.isEmpty) {
      return;
    }

    Employee employee;
    try {
      employee = Employee.fromQrPayload(rawValue);
    } on Object {
      if (!mounted) {
        return;
      }
      setState(() {
        _errorMessage = 'That QR code is not a valid employee code.';
      });
      return;
    }

    final detectedAt = DateTime.now();
    if (_lastEmployeeId == employee.employeeId &&
        _lastScanAt != null &&
        detectedAt.difference(_lastScanAt!) < const Duration(seconds: 3)) {
      return;
    }

    _isProcessing = true;
    await _controller.stop();
    if (!mounted) {
      return;
    }

    final now = detectedAt;
    final date = DateFormat('yyyy-MM-dd').format(now);
    final time = DateFormat('HH:mm:ss').format(now);
    final displayTime = DateFormat('hh:mm a').format(now);

    try {
      final eventType = await DatabaseHelper.instance.nextEventType(
        employee.employeeId,
        date,
      );
      await DatabaseHelper.instance.insertAttendance(
        Attendance(
          employeeId: employee.employeeId,
          fullName: employee.fullName,
          department: employee.department,
          position: employee.position,
          date: date,
          time: time,
          eventType: eventType,
          programTitle: widget.programTitle,
        ),
      );
      _lastEmployeeId = employee.employeeId;
      _lastScanAt = now;

      if (mounted) {
        await _showSuccessDialog(employee, displayTime, eventType);
      }
    } catch (_) {
      if (mounted) {
        _showMessage('Unable to record attendance.');
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessing = false;
          _errorMessage = null;
        });
        await _controller.start();
      }
    }
  }

  Future<void> _showSuccessDialog(
    Employee employee,
    String time,
    String eventType,
  ) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        Future<void>.delayed(const Duration(seconds: 2), () {
          if (dialogContext.mounted) {
            Navigator.of(dialogContext).pop();
          }
        });

        return Dialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: AppTheme.softGreen,
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppTheme.success,
                    size: 38,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  eventType == 'CHECK IN'
                      ? '✓ Check In Recorded'
                      : '✓ Check Out Recorded',
                  style: Theme.of(context).textTheme.titleLarge,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 18),
                _SuccessDetail(label: 'Employee', value: employee.fullName),
                _SuccessDetail(
                  label: 'Employee ID',
                  value: employee.employeeId,
                ),
                _SuccessDetail(label: 'Time', value: time),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
      );
  }

  Future<void> _switchCamera() async {
    if (_isProcessing) {
      return;
    }

    await _controller.switchCamera();
    if (mounted) {
      setState(() => _isUsingFrontCamera = !_isUsingFrontCamera);
    }
  }

  Future<void> _toggleTorch() async {
    if (_isProcessing) {
      return;
    }

    await _controller.toggleTorch();
    if (mounted) {
      setState(() => _isTorchOn = !_isTorchOn);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: const Text('Scan Employee QR'),
        backgroundColor: AppTheme.deepGreen,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: _isProcessing ? null : _toggleTorch,
            tooltip: _isTorchOn ? 'Turn flash off' : 'Turn flash on',
            icon: Icon(_isTorchOn ? Icons.flash_on : Icons.flash_off),
          ),
          IconButton(
            onPressed: _isProcessing ? null : _switchCamera,
            tooltip: _isUsingFrontCamera
                ? 'Switch to rear camera'
                : 'Switch to front camera',
            icon: const Icon(Icons.flip_camera_android),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(controller: _controller, onDetect: _handleDetection),
          Center(child: _ScannerFrame(animation: _scanAnimationController)),
          Align(
            alignment: Alignment.topCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(30),
                  ),
                  child: const Text(
                    'Align the employee QR code within the frame',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.topCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.only(top: 78, left: 24, right: 24),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.deepGreen.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    widget.programTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_errorMessage != null)
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.deepGreen,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(
                          _errorMessage!,
                          style: const TextStyle(color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ScannerFrame extends StatelessWidget {
  const _ScannerFrame({required this.animation});

  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, child) {
        return SizedBox(
          width: 278,
          height: 278,
          child: Stack(
            children: [
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 2),
                  borderRadius: BorderRadius.circular(26),
                ),
              ),
              Positioned(
                left: 16,
                right: 16,
                top: 18 + (animation.value * 222),
                child: Container(
                  height: 3,
                  decoration: BoxDecoration(
                    color: AppTheme.accent,
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: const [
                      BoxShadow(color: Color(0xAA39A96B), blurRadius: 10),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SuccessDetail extends StatelessWidget {
  const _SuccessDetail({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Text(label, style: Theme.of(context).textTheme.bodyMedium),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.ink,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
