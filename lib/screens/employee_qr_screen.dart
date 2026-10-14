import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/theme/app_theme.dart';
import '../models/employee.dart';
import '../services/employee_storage_service.dart';
import 'employee_registration_screen.dart';

class EmployeeQrScreen extends StatefulWidget {
  const EmployeeQrScreen({super.key, this.employee});

  final Employee? employee;

  @override
  State<EmployeeQrScreen> createState() => _EmployeeQrScreenState();
}

class _EmployeeQrScreenState extends State<EmployeeQrScreen> {
  final _storageService = EmployeeStorageService();
  Employee? _employee;
  String? _errorMessage;
  bool _isDownloading = false;

  @override
  void initState() {
    super.initState();
    _loadEmployee();
  }

  Future<void> _loadEmployee() async {
    final savedEmployee =
        await _storageService.loadEmployee() ?? widget.employee;

    if (!mounted) {
      return;
    }

    setState(() {
      _employee = savedEmployee;
      _errorMessage = savedEmployee == null
          ? 'No employee profile was found. Please register first.'
          : null;
    });
  }

  Future<void> _editEmployee() async {
    final employee = _employee;
    if (employee == null) {
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const EmployeeRegistrationScreen(isEditing: true),
      ),
    );

    if (mounted) {
      await _loadEmployee();
    }
  }

  Future<void> _downloadQr() async {
    final employee = _employee;
    if (employee == null || _isDownloading) {
      return;
    }

    setState(() => _isDownloading = true);

    try {
      final hasAccess = await Gal.hasAccess(toAlbum: true);
      if (!hasAccess && !await Gal.requestAccess(toAlbum: true)) {
        if (mounted) {
          _showMessage('Gallery permission was denied. QR code was not saved.');
        }
        return;
      }

      final imageBytes = await _buildQrImage(employee);
      final employeeId = employee.employeeId.replaceAll(
        RegExp(r'[^A-Za-z0-9_-]'),
        '_',
      );
      await Gal.putImageBytes(
        imageBytes,
        album: 'TDM Attendance',
        name: 'QR_Attendance_$employeeId',
      );

      if (mounted) {
        _showMessage('QR image saved to the gallery.');
      }
    } on GalException {
      if (mounted) {
        _showMessage('Unable to save QR image. Please allow gallery access.');
      }
    } on Object {
      if (mounted) {
        _showMessage('Unable to save QR image.');
      }
    } finally {
      if (mounted) {
        setState(() => _isDownloading = false);
      }
    }
  }

  Future<Uint8List> _buildQrImage(Employee employee) async {
    final qrPainter = QrPainter(
      data: employee.toQrPayload(),
      version: QrVersions.auto,
      gapless: true,
    );
    final qrData = await qrPainter.toImageData(
      700,
      format: ui.ImageByteFormat.png,
    );
    if (qrData == null) {
      throw const FormatException('Unable to render the QR code.');
    }

    final qrImage = await _decodeImage(qrData.buffer.asUint8List());
    const imageWidth = 1000;
    const cardLeft = 36.0;
    const cardTop = 32.0;
    const cardRight = 964.0;
    const headerHeight = 190.0;
    const qrPanelTop = 245.0;
    const qrPanelSize = 780.0;
    const qrSize = 700.0;
    const textWidth = 840.0;
    const detailGap = 18.0;
    const detailTop = 1055.0;
    final details = <(String, double, FontWeight)>[
      (employee.employeeId, 52, FontWeight.w900),
      (employee.fullName, 36, FontWeight.w700),
      (employee.position, 29, FontWeight.w600),
      (employee.department, 29, FontWeight.w600),
    ];
    final textPainters = <TextPainter>[];
    var detailBottom = detailTop;
    for (var index = 0; index < details.length; index++) {
      final (value, fontSize, fontWeight) = details[index];
      final textPainter = TextPainter(
        text: TextSpan(
          text: value,
          style: TextStyle(
            color: AppTheme.ink,
            fontSize: fontSize,
            fontWeight: fontWeight,
            height: 1.2,
          ),
        ),
        textDirection: TextDirection.ltr,
        textAlign: TextAlign.center,
      )..layout(maxWidth: textWidth);
      if (index > 0) {
        detailBottom += detailGap;
      }
      textPainters.add(textPainter);
      detailBottom += textPainter.height;
    }

    const footerGap = 30.0;
    const cardBottomPadding = 42.0;
    final imageHeight = (detailBottom + footerGap + cardBottomPadding).ceil();
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, imageWidth.toDouble(), imageHeight.toDouble()),
      Paint()..color = const Color(0xFFF1F6F2),
    );

    final cardRect = Rect.fromLTRB(
      cardLeft,
      cardTop,
      cardRight,
      imageHeight - cardTop,
    );
    final cardRRect = RRect.fromRectAndRadius(
      cardRect,
      const Radius.circular(34),
    );
    canvas.drawRRect(
      cardRRect,
      Paint()
        ..color = Colors.white
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 18),
    );
    canvas.drawRRect(cardRRect, Paint()..color = Colors.white);

    final headerPath = Path()
      ..moveTo(cardLeft, cardTop + headerHeight)
      ..lineTo(cardLeft, cardTop + 34)
      ..quadraticBezierTo(cardLeft, cardTop, cardLeft + 34, cardTop)
      ..lineTo(cardRight - 34, cardTop)
      ..quadraticBezierTo(cardRight, cardTop, cardRight, cardTop + 34)
      ..lineTo(cardRight, cardTop + headerHeight)
      ..close();
    canvas.drawPath(headerPath, Paint()..color = AppTheme.deepGreen);

    _drawCenteredImageText(
      canvas,
      'TDM',
      top: cardTop + 42,
      width: imageWidth.toDouble(),
      fontSize: 58,
      fontWeight: FontWeight.w800,
      color: Colors.white,
    );
    _drawCenteredImageText(
      canvas,
      'EMPLOYEE ATTENDANCE',
      top: cardTop + 116,
      width: imageWidth.toDouble(),
      fontSize: 20,
      fontWeight: FontWeight.w600,
      color: AppTheme.onPrimaryMuted,
    );

    final qrPanelRect = Rect.fromLTWH(
      110,
      qrPanelTop,
      qrPanelSize,
      qrPanelSize,
    );
    final qrPanelRRect = RRect.fromRectAndRadius(
      qrPanelRect,
      const Radius.circular(24),
    );
    canvas.drawRRect(qrPanelRRect, Paint()..color = Colors.white);
    canvas.drawRRect(
      qrPanelRRect,
      Paint()
        ..color = AppTheme.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    canvas.drawImageRect(
      qrImage,
      Rect.fromLTWH(0, 0, qrImage.width.toDouble(), qrImage.height.toDouble()),
      const Rect.fromLTWH(150, 285, qrSize, qrSize),
      Paint()..filterQuality = FilterQuality.high,
    );

    var textTop = detailTop;
    for (var index = 0; index < textPainters.length; index++) {
      if (index > 0) {
        textTop += detailGap;
      }
      final textPainter = textPainters[index];
      textPainter.paint(
        canvas,
        Offset((imageWidth - textPainter.width) / 2, textTop),
      );
      textTop += textPainter.height;
    }

    final footerY = detailBottom + footerGap;
    canvas.drawLine(
      Offset(330, footerY),
      Offset(670, footerY),
      Paint()
        ..color = AppTheme.accent
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      cardRRect,
      Paint()
        ..color = AppTheme.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    final image = await recorder.endRecording().toImage(
      imageWidth,
      imageHeight,
    );
    final imageData = await image.toByteData(format: ui.ImageByteFormat.png);
    if (imageData == null) {
      throw const FormatException('Unable to encode the QR image.');
    }
    return imageData.buffer.asUint8List();
  }

  Future<ui.Image> _decodeImage(Uint8List bytes) {
    final completer = Completer<ui.Image>();
    ui.decodeImageFromList(bytes, completer.complete);
    return completer.future;
  }

  void _drawCenteredImageText(
    Canvas canvas,
    String value, {
    required double top,
    required double width,
    required double fontSize,
    required FontWeight fontWeight,
    required Color color,
  }) {
    final textPainter = TextPainter(
      text: TextSpan(
        text: value,
        style: TextStyle(
          color: color,
          fontSize: fontSize,
          fontWeight: fontWeight,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout(maxWidth: width);
    textPainter.paint(canvas, Offset((width - textPainter.width) / 2, top));
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final employee = _employee;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My QR Code'),
        actions: [
          if (employee != null)
            IconButton(
              onPressed: _editEmployee,
              tooltip: 'Edit profile',
              icon: const Icon(Icons.edit_outlined),
            ),
        ],
      ),
      body: SafeArea(
        child: _errorMessage != null
            ? _EmptyProfile(message: _errorMessage!)
            : employee == null
            ? const Center(child: CircularProgressIndicator())
            : _QrContent(
                employee: employee,
                onEdit: _editEmployee,
                onDownload: _downloadQr,
                isDownloading: _isDownloading,
              ),
      ),
    );
  }
}

class _QrContent extends StatelessWidget {
  const _QrContent({
    required this.employee,
    required this.onEdit,
    required this.onDownload,
    required this.isDownloading,
  });

  final Employee employee;
  final VoidCallback onEdit;
  final VoidCallback onDownload;
  final bool isDownloading;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Your attendance pass',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            ),
            const SizedBox(height: 18),
            _ProfileCard(employee: employee),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x1416804B),
                    blurRadius: 22,
                    offset: Offset(0, 10),
                  ),
                ],
                border: Border.all(color: AppTheme.border),
              ),
              child: Column(
                children: [
                  QrImageView(
                    data: employee.toQrPayload(),
                    size: 245,
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.qr_code_scanner,
                        color: AppTheme.primary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Show this QR code to the administrator',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: AppTheme.primary,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: onEdit,
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Edit Profile'),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: isDownloading ? null : onDownload,
              icon: isDownloading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.download_outlined),
              label: Text(isDownloading ? 'Saving QR...' : 'Download QR'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.employee});

  final Employee employee;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.deepGreen, AppTheme.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: Colors.white.withValues(alpha: 0.16),
            child: Text(
              employee.fullName.trim().isEmpty
                  ? '?'
                  : employee.fullName.trim()[0].toUpperCase(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  employee.fullName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'ID ${employee.employeeId}',
                  style: const TextStyle(color: AppTheme.onPrimaryMuted),
                ),
                const SizedBox(height: 3),
                Text(
                  '${employee.department}  •  ${employee.position}',
                  style: const TextStyle(color: AppTheme.onPrimaryMuted),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyProfile extends StatelessWidget {
  const _EmptyProfile({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.person_off_outlined,
              size: 56,
              color: AppTheme.muted,
            ),
            const SizedBox(height: 14),
            Text(message, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
