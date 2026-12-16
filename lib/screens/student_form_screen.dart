import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../models/student.dart';
import '../services/api_service.dart';

class StudentFormScreen extends StatefulWidget {
  const StudentFormScreen({super.key, this.student});

  final Student? student;

  @override
  State<StudentFormScreen> createState() => _StudentFormScreenState();
}

class _StudentFormScreenState extends State<StudentFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _courseController;
  late final TextEditingController _yearLevelController;
  late final TextEditingController _studentNumberController;
  bool _isSaving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final student = widget.student;
    _nameController = TextEditingController(text: student?.name ?? '');
    _emailController = TextEditingController(text: student?.email ?? '');
    _courseController = TextEditingController(text: student?.course ?? '');
    _yearLevelController = TextEditingController(
      text: student?.yearLevel.toString() ?? '1',
    );
    _studentNumberController = TextEditingController(
      text: student?.studentNumber ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _courseController.dispose();
    _yearLevelController.dispose();
    _studentNumberController.dispose();
    super.dispose();
  }

  String? _requiredText(String? value, String label) {
    if (value == null || value.trim().isEmpty) return '$label is required.';
    return null;
  }

  String? _validateEmail(String? value) {
    final required = _requiredText(value, 'Email');
    if (required != null) return required;
    if (!value!.trim().contains('@')) return 'Enter a valid email address.';
    return null;
  }

  String? _validateYearLevel(String? value) {
    final yearLevel = int.tryParse(value?.trim() ?? '');
    if (yearLevel == null || yearLevel < 1 || yearLevel > 5) {
      return 'Enter a year level from 1 to 5.';
    }
    return null;
  }

  String _errorMessage(DioException exception) {
    final responseData = exception.response?.data;
    if (responseData is Map && responseData['message'] is String) {
      return responseData['message'] as String;
    }
    return 'Could not save this student. Check your connection and try again.';
  }

  Future<void> _saveStudent() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });

    final data = {
      'name': _nameController.text.trim(),
      'email': _emailController.text.trim(),
      'course': _courseController.text.trim(),
      'year_level': int.parse(_yearLevelController.text.trim()),
      'student_number': _studentNumberController.text.trim().isEmpty
          ? null
          : _studentNumberController.text.trim(),
    };

    try {
      final savedStudent = widget.student == null
          ? await ApiService().createStudent(data)
          : await ApiService().updateStudent(widget.student!.id, data);
      if (mounted) Navigator.of(context).pop(savedStudent);
    } on DioException catch (exception) {
      if (!mounted) return;
      setState(() => _error = _errorMessage(exception));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.student != null;
    return Scaffold(
      appBar: AppBar(title: Text(isEditing ? 'Edit student' : 'Add student')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              if (_error != null)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _error!,
                    style: const TextStyle(color: Colors.red),
                  ),
                ),
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Full name',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => _requiredText(value, 'Name'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  border: OutlineInputBorder(),
                ),
                validator: _validateEmail,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _courseController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Course',
                  border: OutlineInputBorder(),
                ),
                validator: (value) => _requiredText(value, 'Course'),
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _yearLevelController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Year level (1-5)',
                  border: OutlineInputBorder(),
                ),
                validator: _validateYearLevel,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _studentNumberController,
                decoration: const InputDecoration(
                  labelText: 'Student number (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isSaving ? null : _saveStudent,
                  child: _isSaving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(isEditing ? 'Save changes' : 'Create student'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
