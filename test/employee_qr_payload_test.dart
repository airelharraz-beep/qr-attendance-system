import 'package:flutter_test/flutter_test.dart';
import 'package:qr_attendance_system/models/employee.dart';

void main() {
  group('Employee.fromQrPayload', () {
    test('parses snake_case employee fields', () {
      final employee = Employee.fromQrPayload(
        '{"employee_id":"TDM001","name":"Ahmad Ali",'
        '"position":"Executive","department":"IT"}',
      );

      expect(employee.employeeId, 'TDM001');
      expect(employee.fullName, 'Ahmad Ali');
      expect(employee.position, 'Executive');
      expect(employee.department, 'IT');
    });

    test('continues to parse camelCase employee fields', () {
      final employee = Employee.fromQrPayload(
        '{"employeeId":"TDM002","fullName":"Sara Lee",'
        '"position":"Manager","department":"Finance"}',
      );

      expect(employee.employeeId, 'TDM002');
      expect(employee.fullName, 'Sara Lee');
      expect(employee.position, 'Manager');
      expect(employee.department, 'Finance');
    });

    test('rejects missing or empty employee IDs', () {
      expect(
        () => Employee.fromQrPayload(
          '{"name":"No ID","position":"Staff","department":"IT"}',
        ),
        throwsFormatException,
      );
      expect(
        () => Employee.fromQrPayload(
          '{"employee_id":"  ","name":"Blank ID",'
          '"position":"Staff","department":"IT"}',
        ),
        throwsFormatException,
      );
    });

    test('rejects non-object and incomplete employee payloads', () {
      expect(() => Employee.fromQrPayload('[]'), throwsFormatException);
      expect(
        () => Employee.fromQrPayload('{"employeeId":"TDM003"}'),
        throwsFormatException,
      );
    });
  });
}