import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task.dart';
import '../utils/database_helper.dart';
import 'package:uuid/uuid.dart';

const _draftTitleKey = 'draft_title';
const _draftDescKey = 'draft_description';

class TaskProvider extends ChangeNotifier {
  final DatabaseHelper _db = DatabaseHelper();
  final _uuid = const Uuid();

  List<Task> _tasks = [];
  bool _isLoading = false;
  String _searchQuery = '';
  TaskStatus? _filterStatus;

  // Draft state
  String _draftTitle = '';
  String _draftDescription = '';

  List<Task> get tasks => _tasks;
  bool get isLoading => _isLoading;
  String get searchQuery => _searchQuery;
  TaskStatus? get filterStatus => _filterStatus;
  String get draftTitle => _draftTitle;
  String get draftDescription => _draftDescription;

  List<Task> get filteredTasks {
    var result = List<Task>.from(_tasks);

    if (_filterStatus != null) {
      result = result.where((t) => t.status == _filterStatus).toList();
    }

    if (_searchQuery.trim().isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result.where((t) => t.title.toLowerCase().contains(q)).toList();
    }

    return result;
  }

  Future<void> loadTasks() async {
    _isLoading = true;
    notifyListeners();
    _tasks = await _db.getAllTasks();
    _isLoading = false;
    notifyListeners();
  }

  Future<void> addTask({
    required String title,
    required String description,
    required DateTime dueDate,
    required TaskStatus status,
    String? blockedById,
  }) async {
    // Simulate 2-second backend delay
    await Future.delayed(const Duration(seconds: 2));

    final task = Task(
      id: _uuid.v4(),
      title: title,
      description: description,
      dueDate: dueDate,
      status: status,
      blockedById: blockedById,
      sortOrder: _tasks.length,
      createdAt: DateTime.now(),
    );

    await _db.insertTask(task);
    _tasks.add(task);
    notifyListeners();
  }

  Future<void> updateTask(Task updated) async {
    // Simulate 2-second backend delay
    await Future.delayed(const Duration(seconds: 2));

    await _db.updateTask(updated);
    final idx = _tasks.indexWhere((t) => t.id == updated.id);
    if (idx != -1) {
      _tasks[idx] = updated;
      notifyListeners();
    }
  }

  Future<void> deleteTask(String id) async {
    await _db.deleteTask(id);
    _tasks.removeWhere((t) => t.id == id);
    // Clear any tasks that were blocked by this one
    for (int i = 0; i < _tasks.length; i++) {
      if (_tasks[i].blockedById == id) {
        _tasks[i] = _tasks[i].copyWith(blockedById: null);
      }
    }
    notifyListeners();
  }

  Task? getTaskById(String id) {
    try {
      return _tasks.firstWhere((t) => t.id == id);
    } catch (_) {
      return null;
    }
  }

  bool isTaskBlocked(Task task) {
    if (task.blockedById == null) return false;
    final blocker = getTaskById(task.blockedById!);
    if (blocker == null) return false;
    return blocker.status != TaskStatus.done;
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void setFilterStatus(TaskStatus? status) {
    _filterStatus = status;
    notifyListeners();
  }

  // Draft persistence
  Future<void> loadDraft() async {
    final prefs = await SharedPreferences.getInstance();
    _draftTitle = prefs.getString(_draftTitleKey) ?? '';
    _draftDescription = prefs.getString(_draftDescKey) ?? '';
    notifyListeners();
  }

  Future<void> saveDraft({required String title, required String description}) async {
    _draftTitle = title;
    _draftDescription = description;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_draftTitleKey, title);
    await prefs.setString(_draftDescKey, description);
  }

  Future<void> clearDraft() async {
    _draftTitle = '';
    _draftDescription = '';
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_draftTitleKey);
    await prefs.remove(_draftDescKey);
  }

  Future<void> reorderTasks(int oldIndex, int newIndex) async {
    if (oldIndex < newIndex) newIndex--;
    final task = _tasks.removeAt(oldIndex);
    _tasks.insert(newIndex, task);
    await _db.updateSortOrders(_tasks);
    notifyListeners();
  }
}
