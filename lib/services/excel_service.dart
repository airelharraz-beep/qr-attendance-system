import 'dart:io';

import 'package:excel/excel.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../database/database_helper.dart';
import '../models/attendance.dart';

class ExcelService {
  ExcelService({DatabaseHelper? databaseHelper})
    : _databaseHelper = databaseHelper ?? DatabaseHelper.instance;

  final DatabaseHelper _databaseHelper;

  Future<File> exportAttendanceReport({String? programTitle}) async {
    final records = await _databaseHelper.getAllAttendance();
    final sortedRecords =
        records.indexed.map((entry) {
          final attendance = entry.$2;
          return (
            index: entry.$1,
            attendance: attendance,
            dateTime: DateTime.tryParse(
              '${attendance.date} ${attendance.time}',
            ),
          );
        }).toList()..sort((left, right) {
          final leftDateTime = left.dateTime;
          final rightDateTime = right.dateTime;
          if (leftDateTime != null && rightDateTime != null) {
            final dateTimeComparison = leftDateTime.compareTo(rightDateTime);
            if (dateTimeComparison != 0) {
              return dateTimeComparison;
            }
          } else if (leftDateTime != null) {
            return -1;
          } else if (rightDateTime != null) {
            return 1;
          } else {
            return left.index.compareTo(right.index);
          }

          final leftId = left.attendance.id;
          final rightId = right.attendance.id;
          if (leftId != null && rightId != null) {
            final idComparison = leftId.compareTo(rightId);
            if (idComparison != 0) {
              return idComparison;
            }
          } else if (leftId != null) {
            return -1;
          } else if (rightId != null) {
            return 1;
          }

          return left.index.compareTo(right.index);
        });
    final exportTitle = _resolveProgramTitle(records, programTitle);
    final excel = Excel.createExcel();
    final sheet = excel['Attendance Report'];

    sheet.appendRow([TextCellValue('Employee Attendance Report')]);
    sheet.appendRow([
      TextCellValue('No.'),
      TextCellValue('Employee ID'),
      TextCellValue('Full Name'),
      TextCellValue('Position'),
      TextCellValue('Department'),
      TextCellValue('Date'),
      TextCellValue('Time'),
      TextCellValue('Event Type'),
      TextCellValue('Program Title'),
    ]);

    for (var index = 0; index < sortedRecords.length; index++) {
      final attendance = sortedRecords[index].attendance;
      sheet.appendRow(_attendanceRow(index + 1, attendance));
    }

    final fileBytes = excel.encode();
    if (fileBytes == null) {
      throw const FormatException('Unable to generate the Excel file.');
    }

    final directory = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File(
      '${directory.path}${Platform.pathSeparator}${_fileNamePart(exportTitle)}_Attendance_$timestamp.xlsx',
    );

    await file.writeAsBytes(fileBytes, flush: true);
    return file;
  }

  Future<ShareResult> shareAttendanceReport(File file) {
    return SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        text: 'Employee Attendance Report',
      ),
    );
  }

  List<CellValue> _attendanceRow(int number, Attendance attendance) {
    return [
      IntCellValue(number),
      TextCellValue(attendance.employeeId),
      TextCellValue(attendance.fullName),
      TextCellValue(attendance.position),
      TextCellValue(attendance.department),
      TextCellValue(attendance.date),
      TextCellValue(attendance.time),
      TextCellValue(attendance.eventType),
      TextCellValue(attendance.programTitle),
    ];
  }

  String _resolveProgramTitle(
    List<Attendance> records,
    String? requestedTitle,
  ) {
    final trimmedTitle = requestedTitle?.trim();
    if (trimmedTitle != null && trimmedTitle.isNotEmpty) {
      return trimmedTitle;
    }

    for (final record in records) {
      if (record.programTitle.trim().isNotEmpty) {
        return record.programTitle.trim();
      }
    }
    return 'Attendance Report';
  }

  String _fileNamePart(String title) {
    final sanitized = title
        .replaceAll(RegExp(r'[\\/:*?"<>|]'), '_')
        .replaceAll(RegExp(r'\s+'), '_')
        .trim();
    return sanitized.isEmpty ? 'Attendance_Report' : sanitized;
  }
}
