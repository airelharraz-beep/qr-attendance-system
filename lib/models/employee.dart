import 'dart:convert';

class Employee {
  const Employee({
    required this.fullName,
    required this.employeeId,
    required this.department,
    required this.position,
  });

  final String fullName;
  final String employeeId;
  final String department;
  final String position;

  Map<String, dynamic> toMap() {
    return {
      'employeeId': employeeId,
      'fullName': fullName,
      'department': department,
      'position': position,
    };
  }

  factory Employee.fromMap(Map<String, dynamic> map) {
    return Employee(
      fullName: map['fullName'] as String,
      employeeId: map['employeeId'] as String,
      department: map['department'] as String,
      position: map['position'] as String,
    );
  }

  String toQrPayload() => jsonEncode(toMap());

  factory Employee.fromQrPayload(String payload) {
    final decoded = jsonDecode(payload);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Employee QR payload must be a JSON object.');
    }

    String requiredField(String primaryKey, [String? alternateKey]) {
      final value =
          decoded[primaryKey] ??
          (alternateKey == null ? null : decoded[alternateKey]);
      if (value is! String) {
        throw FormatException('Missing or invalid $primaryKey field.');
      }
      return value;
    }

    final employeeId = requiredField('employee_id', 'employeeId').trim();
    if (employeeId.isEmpty) {
      throw const FormatException('Employee ID must not be empty.');
    }

    return Employee(
      employeeId: employeeId,
      fullName: requiredField('name', 'fullName'),
      position: requiredField('position'),
      department: requiredField('department'),
    );
  }
}
