import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../models/student.dart';
import '../services/api_service.dart';
import 'student_form_screen.dart';

class StudentDetailScreen extends StatefulWidget {
  const StudentDetailScreen({super.key, required this.student});

  final Student student;

  @override
  State<StudentDetailScreen> createState() => _StudentDetailScreenState();
}

class _StudentDetailScreenState extends State<StudentDetailScreen> {
  late Student _student = widget.student;
  bool _isRefreshing = true;
  bool _showingCachedData = false;
  String? _refreshError;

  @override
  void initState() {
    super.initState();
    _refreshStudent();
  }

  Future<void> _refreshStudent() async {
    try {
      final currentStudent = await ApiService().getStudent(widget.student.id);
      if (!mounted) return;
      setState(() {
        _student = currentStudent;
        _showingCachedData = false;
        _refreshError = null;
        _isRefreshing = false;
      });
    } on DioException catch (exception) {
      if (!mounted) return;
      setState(() {
        _showingCachedData =
            exception.type == DioExceptionType.connectionError ||
            exception.type == DioExceptionType.connectionTimeout ||
            exception.type == DioExceptionType.receiveTimeout ||
            exception.type == DioExceptionType.sendTimeout;
        _refreshError = _showingCachedData ? null : 'Could not refresh this student record. The saved details are shown.';
        _isRefreshing = false;
      });
    } on FormatException catch (exception) {
      if (!mounted) return;
      setState(() {
        _showingCachedData = false;
        _refreshError =
            'The server returned invalid student data: ${exception.message}';
        _isRefreshing = false;
      });
    }
  }

  Future<void> _editStudent() async {
    final updatedStudent = await Navigator.of(context).push<Student>(
      MaterialPageRoute(builder: (_) => StudentFormScreen(student: _student)),
    );
    if (updatedStudent != null && mounted) {
      Navigator.of(context).pop(updatedStudent);
    }
  }

  Widget _detailRow(String label, String value) {
    return ListTile(
      title: Text(label, style: const TextStyle(color: Colors.grey)),
      subtitle: Text(value, style: Theme.of(context).textTheme.titleMedium),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Student details'),
        actions: [
          IconButton(
            tooltip: 'Edit student',
            onPressed: _editStudent,
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        children: [
          if (_isRefreshing) const LinearProgressIndicator(),
          if (_showingCachedData)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: const Row(
                children: [
                  Icon(Icons.cloud_off),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Showing the student details available offline.',
                    ),
                  ),
                ],
              ),
            ),
          if (_refreshError != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Theme.of(context).colorScheme.errorContainer,
              child: Row(
                children: [
                  const Icon(Icons.error_outline),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_refreshError!)),
                ],
              ),
            ),
          const SizedBox(height: 20),
          CircleAvatar(
            radius: 42,
            child: Text(
              _student.name.isEmpty ? '?' : _student.name[0].toUpperCase(),
              style: const TextStyle(fontSize: 32),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: Text(
              _student.name,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
          ),
          _detailRow('Email', _student.email),
          _detailRow('Course', _student.course),
          _detailRow('Year level', _student.yearLevel.toString()),
          _detailRow(
            'Student number',
            _student.studentNumber ?? 'Not provided',
          ),
        ],
      ),
    );
  }
}
