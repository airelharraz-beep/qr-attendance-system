import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/employee.dart';

class EmployeeStorageService {
  static const _employeeProfileKey = 'employee_profile';

  Future<Employee?> loadEmployee() async {
    final preferences = await SharedPreferences.getInstance();
    final encodedEmployee = preferences.getString(_employeeProfileKey);

    if (encodedEmployee == null) {
      return null;
    }

    return Employee.fromMap(
      jsonDecode(encodedEmployee) as Map<String, dynamic>,
    );
  }

  Future<bool> saveEmployee(Employee employee) async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.setString(
      _employeeProfileKey,
      jsonEncode(employee.toMap()),
    );
  }
}
