import 'package:flutter/material.dart';
import '../models/task_model.dart';
import '../repositories/task_repository.dart';

enum TaskStatus { initial, loading, loaded, error }

class TaskViewModel extends ChangeNotifier {
  TaskRepository? _taskRepository;

  TaskStatus _status = TaskStatus.initial;
  List<TaskModel> _tasks = [];
  String? _errorMessage;
  String _filterStatus = 'all';

  TaskStatus get status => _status;

  String? get errorMessage => _errorMessage;

  bool get isLoading => _status == TaskStatus.loading;

  String get filterStatus => _filterStatus;

  List<TaskModel> get allTasks => List.from(_tasks);

  List<TaskModel> get tasks {
    switch (_filterStatus) {
      case 'active':
        return _tasks.where((t) => !t.isCompleted).toList();
      case 'completed':
        return _tasks.where((t) => t.isCompleted).toList();
      default:
        return List.from(_tasks);
    }
  }

  int get totalTasks => _tasks.length;

  int get completedTasks => _tasks.where((t) => t.isCompleted).length;

  int get activeTasks => _tasks.where((t) => !t.isCompleted).length;

  Future<void> initialize(String userId, String idToken) async {
    _taskRepository = TaskRepository(userId: userId, idToken: idToken);
    await fetchTasks();
  }

  Future<void> fetchTasks() async {
    if (_taskRepository == null) return;

    _status = TaskStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      _tasks = await _taskRepository!.fetchTasks();
      _status = TaskStatus.loaded;
    } catch (e) {
      _status = TaskStatus.error;
      _errorMessage = e.toString();
    }
    notifyListeners();
  }

  Future<bool> addTask({
    required String title,
    required String description,
  }) async {
    if (_taskRepository == null) return false;
    if (title.trim().isEmpty) {
      _errorMessage = 'Task title cannot be empty';
      notifyListeners();
      return false;
    }

    try {
      final newTask = await _taskRepository!.addTask(
        title: title.trim(),
        description: description.trim(),
      );
      _tasks.insert(0, newTask);
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<bool> updateTask({
    required String taskId,
    required String title,
    required String description,
  }) async {
    if (_taskRepository == null) return false;
    if (title.trim().isEmpty) {
      _errorMessage = 'Task title cannot be empty';
      notifyListeners();
      return false;
    }

    try {
      final taskIndex = _tasks.indexWhere((t) => t.id == taskId);
      if (taskIndex == -1) return false;

      final updatedTask = _tasks[taskIndex].copyWith(
        title: title.trim(),
        description: description.trim(),
      );

      await _taskRepository!.updateTask(updatedTask);
      _tasks[taskIndex] = updatedTask;
      _errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  Future<void> toggleTaskCompletion(String taskId) async {
    if (_taskRepository == null) return;

    final taskIndex = _tasks.indexWhere((t) => t.id == taskId);
    if (taskIndex == -1) return;

    final newStatus = !_tasks[taskIndex].isCompleted;

    _tasks[taskIndex] = _tasks[taskIndex].copyWith(isCompleted: newStatus);
    notifyListeners();

    try {
      await _taskRepository!.toggleTaskCompletion(taskId, newStatus);
    } catch (e) {
      _tasks[taskIndex] = _tasks[taskIndex].copyWith(isCompleted: !newStatus);
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

  Future<bool> deleteTask(String taskId) async {
    if (_taskRepository == null) return false;

    final taskIndex = _tasks.indexWhere((t) => t.id == taskId);
    final taskBackup = taskIndex != -1 ? _tasks[taskIndex] : null;

    if (taskIndex != -1) {
      _tasks.removeAt(taskIndex);
      notifyListeners();
    }

    try {
      await _taskRepository!.deleteTask(taskId);
      return true;
    } catch (e) {
      if (taskBackup != null && taskIndex != -1) {
        _tasks.insert(taskIndex, taskBackup);
      }
      _errorMessage = e.toString();
      notifyListeners();
      return false;
    }
  }

  void setFilter(String filter) {
    _filterStatus = filter;
    notifyListeners();
  }

  void refreshToken(String newToken) {
    _taskRepository?.idToken = newToken;
  }

  void clearTasks() {
    _tasks = [];
    _taskRepository = null;
    _status = TaskStatus.initial;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
