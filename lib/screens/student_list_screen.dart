import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../models/student.dart';
import '../services/api_service.dart';
import '../services/student_cache.dart';
import 'student_detail_screen.dart';
import 'student_form_screen.dart';

class StudentListScreen extends StatefulWidget {
  const StudentListScreen({super.key});

  @override
  State<StudentListScreen> createState() => _StudentListScreenState();
}

class _StudentListScreenState extends State<StudentListScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();
  final _studentCache = StudentCache();
  Timer? _searchDebounce;
  List<Student> _students = [];
  String _activeSearch = '';
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  int _requestVersion = 0;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isOffline = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    _loadFirstPage();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _scrollController
      ..removeListener(_onScroll)
      ..dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.extentAfter < 300) {
      _loadNextPage();
    }
  }

  void _onSearchChanged(String value) {
    setState(() {});
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), _loadFirstPage);
  }

  bool _isNetworkFailure(DioException exception) {
    return exception.type == DioExceptionType.connectionError ||
        exception.type == DioExceptionType.connectionTimeout ||
        exception.type == DioExceptionType.receiveTimeout ||
        exception.type == DioExceptionType.sendTimeout;
  }

  Future<void> _loadFirstPage() async {
    final requestVersion = ++_requestVersion;
    final search = _searchController.text.trim();
    setState(() {
      _isLoading = true;
      _isLoadingMore = false;
      _activeSearch = search;
      _error = null;
      _isOffline = false;
    });

    try {
      final result = await ApiService().getStudents(search: search);
      if (!mounted || requestVersion != _requestVersion) return;
      setState(() {
        _students = result.students;
        _currentPage = result.currentPage;
        _lastPage = result.lastPage;
        _total = result.total;
        _isLoading = false;
      });
      if (search.isEmpty) {
        try {
          await _studentCache.save(result.students);
        } on StateError catch (exception) {
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(exception.message)));
          }
        }
      }
    } on DioException catch (exception) {
      if (!mounted || requestVersion != _requestVersion) return;
      if (search.isEmpty && _isNetworkFailure(exception)) {
        try {
          final cachedStudents = await _studentCache.load();
          if (!mounted) return;
          if (cachedStudents.isNotEmpty) {
            setState(() {
              _students = cachedStudents;
              _currentPage = 1;
              _lastPage = 1;
              _total = cachedStudents.length;
              _isOffline = true;
              _isLoading = false;
            });
            return;
          }
        } on FormatException catch (cacheException) {
          if (!mounted) return;
          setState(() {
            _error = 'Saved student data is invalid: ${cacheException.message}';
            _isLoading = false;
          });
          return;
        }
      }
      setState(() {
        _error = _errorMessage(exception);
        _isLoading = false;
      });
    } on FormatException catch (exception) {
      if (!mounted || requestVersion != _requestVersion) return;
      setState(() {
        _error =
            'The server returned invalid student data: ${exception.message}';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadNextPage() async {
    if (_isLoading ||
        _isLoadingMore ||
        _currentPage >= _lastPage ||
        _isOffline) {
      return;
    }
    final requestVersion = _requestVersion;
    setState(() => _isLoadingMore = true);
    try {
      final result = await ApiService().getStudents(
        page: _currentPage + 1,
        search: _activeSearch,
      );
      if (!mounted || requestVersion != _requestVersion) return;
      setState(() {
        _students = [..._students, ...result.students];
        _currentPage = result.currentPage;
        _lastPage = result.lastPage;
        _total = result.total;
        _isLoadingMore = false;
      });
    } on DioException catch (exception) {
      if (!mounted || requestVersion != _requestVersion) return;
      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_errorMessage(exception))));
    } on FormatException catch (exception) {
      if (!mounted || requestVersion != _requestVersion) return;
      setState(() => _isLoadingMore = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Invalid student data: ${exception.message}')),
      );
    }
  }

  String _errorMessage(DioException exception) {
    final responseData = exception.response?.data;
    if (responseData is Map && responseData['message'] is String) {
      return responseData['message'] as String;
    }
    return 'Could not load students. Check your connection and try again.';
  }

  Future<void> _openForm({Student? student}) async {
    final savedStudent = await Navigator.of(context).push<Student>(
      MaterialPageRoute(builder: (_) => StudentFormScreen(student: student)),
    );
    if (savedStudent != null) {
      await _loadFirstPage();
    }
  }

  Future<void> _openDetails(Student student) async {
    final updatedStudent = await Navigator.of(context).push<Student>(
      MaterialPageRoute(builder: (_) => StudentDetailScreen(student: student)),
    );
    if (updatedStudent != null) {
      await _loadFirstPage();
    }
  }

  Future<void> _deleteStudent(Student student) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete student?'),
        content: Text('Remove ${student.name} from the student records?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    final previousStudents = List<Student>.of(_students);
    final previousTotal = _total;
    final previousSearch = _activeSearch;
    setState(() {
      _students = _students.where((item) => item.id != student.id).toList();
      _total = (_total - 1).clamp(0, 1 << 31);
    });

    try {
      await ApiService().deleteStudent(student.id);
      if (previousSearch.isEmpty) {
        try {
          await _studentCache.save(_students);
        } on StateError catch (exception) {
          if (mounted) {
            ScaffoldMessenger.of(context)
                .showSnackBar(SnackBar(content: Text(exception.message)));
          }
        }
      }
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('${student.name} was deleted.')));
    } on DioException catch (exception) {
      if (!mounted) return;
      setState(() {
        _students = previousStudents;
        _total = previousTotal;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Delete failed: ${_errorMessage(exception)}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Students'),
        actions: [
          IconButton(
            tooltip: 'Refresh students',
            onPressed: _loadFirstPage,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add student'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              decoration: InputDecoration(
                hintText: 'Search name, email, course, or student number',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          _loadFirstPage();
                        },
                        icon: const Icon(Icons.clear),
                      ),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          if (_isOffline)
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
                      'Offline: showing the last saved student list.',
                    ),
                  ),
                ],
              ),
            ),
          if (_isLoading && _students.isNotEmpty)
            const LinearProgressIndicator(),
          if (_error != null && _students.isNotEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              color: Theme.of(context).colorScheme.errorContainer,
              child: Row(
                children: [
                  const Icon(Icons.error_outline),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_error!)),
                  TextButton(
                    onPressed: _loadFirstPage,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          if (_error != null && _students.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 44),
                    const SizedBox(height: 8),
                    Text(_error!, textAlign: TextAlign.center),
                    TextButton(
                      onPressed: _loadFirstPage,
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else if (_isLoading && _students.isEmpty)
            const Expanded(child: Center(child: CircularProgressIndicator()))
          else if (_students.isEmpty)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.school_outlined, size: 48),
                    const SizedBox(height: 8),
                    Text(
                      _searchController.text.isEmpty
                          ? 'No students yet.'
                          : 'No students match your search.',
                    ),
                  ],
                ),
              ),
            )
          else
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadFirstPage,
                child: ListView.builder(
                  controller: _scrollController,
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 88),
                  itemCount: _students.length + (_isLoadingMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index == _students.length) {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                    final student = _students[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
                          child: Text(
                            student.name.isEmpty
                                ? '?'
                                : student.name[0].toUpperCase(),
                          ),
                        ),
                        title: Text(student.name),
                        subtitle: Text(
                          '${student.course} · Year ${student.yearLevel}\n${student.email}',
                        ),
                        isThreeLine: true,
                        onTap: () => _openDetails(student),
                        trailing: PopupMenuButton<String>(
                          tooltip: 'Student actions',
                          onSelected: (action) {
                            if (action == 'edit') _openForm(student: student);
                            if (action == 'delete') _deleteStudent(student);
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(value: 'edit', child: Text('Edit')),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete'),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          if (_students.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('$_total student${_total == 1 ? '' : 's'}'),
            ),
        ],
      ),
    );
  }
}
