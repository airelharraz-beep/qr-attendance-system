import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import '../models/employee.dart';
import '../services/employee_storage_service.dart';
import 'employee_qr_screen.dart';

class EmployeeRegistrationScreen extends StatefulWidget {
  const EmployeeRegistrationScreen({super.key, this.isEditing = false});

  final bool isEditing;

  @override
  State<EmployeeRegistrationScreen> createState() =>
      _EmployeeRegistrationScreenState();
}

class _EmployeeRegistrationScreenState
    extends State<EmployeeRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _employeeIdController = TextEditingController();
  final _departmentController = TextEditingController();
  final _positionController = TextEditingController();
  final _storageService = EmployeeStorageService();

  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadExistingEmployee();
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _employeeIdController.dispose();
    _departmentController.dispose();
    _positionController.dispose();
    super.dispose();
  }

  Future<void> _loadExistingEmployee() async {
    final employee = await _storageService.loadEmployee();

    if (!mounted) {
      return;
    }

    if (employee != null && !widget.isEditing) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => EmployeeQrScreen(employee: employee),
        ),
      );
      return;
    }

    if (employee != null && widget.isEditing) {
      _fullNameController.text = employee.fullName;
      _employeeIdController.text = employee.employeeId;
      _departmentController.text = employee.department;
      _positionController.text = employee.position;
    }

    setState(() => _isLoading = false);
  }

  String? _requiredValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'This field is required';
    }
    return null;
  }

  Future<void> _registerEmployee() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      final existingEmployee = await _storageService.loadEmployee();
      final employeeId = _employeeIdController.text.trim();

      if (!widget.isEditing &&
          existingEmployee != null &&
          existingEmployee.employeeId.toLowerCase() !=
              employeeId.toLowerCase()) {
        if (mounted) {
          _showError('An employee is already registered on this device.');
        }
        return;
      }

      final employee = Employee(
        fullName: _fullNameController.text.trim(),
        employeeId: employeeId,
        department: _departmentController.text.trim(),
        position: _positionController.text.trim(),
      );

      await _storageService.saveEmployee(employee);

      if (!mounted) {
        return;
      }

      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => EmployeeQrScreen(employee: employee),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isEditing ? 'Edit Profile' : 'Employee Registration',
        ),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(20),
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
                    const Icon(
                      Icons.badge_outlined,
                      color: Colors.white,
                      size: 34,
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.isEditing
                                ? 'Update your profile'
                                : 'Create your profile',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 5),
                          const Text(
                            'Your details will be stored securely on this device.',
                            style: TextStyle(color: AppTheme.onPrimaryMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              TextFormField(
                controller: _fullNameController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  border: OutlineInputBorder(),
                ),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _employeeIdController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Employee ID',
                  border: OutlineInputBorder(),
                ),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _departmentController,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'Department',
                  border: OutlineInputBorder(),
                ),
                validator: _requiredValidator,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _positionController,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  labelText: 'Position',
                  border: OutlineInputBorder(),
                ),
                validator: _requiredValidator,
                onFieldSubmitted: (_) => _registerEmployee(),
              ),
              const SizedBox(height: 24),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _isSaving ? null : _registerEmployee,
                icon: _isSaving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.arrow_forward_rounded),
                label: Text(
                  widget.isEditing
                      ? 'Save Changes'
                      : 'Register and Show QR Code',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
