import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/task_model.dart';

class TaskRepository {
  static const String _baseUrl =
      'https://todoapp-f166e-default-rtdb.asia-southeast1.firebasedatabase.app';

  final String userId;
  String idToken;

  TaskRepository({required this.userId, required this.idToken});

  String get _tasksUrl => '$_baseUrl/users/$userId/tasks';

  Future<List<TaskModel>> fetchTasks() async {
    try {
      final response = await http.get(
        Uri.parse('$_tasksUrl.json?auth=$idToken'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data == null) return [];

        final Map<String, dynamic> tasksMap = data as Map<String, dynamic>;
        final List<TaskModel> tasks = tasksMap.entries
            .map(
              (entry) => TaskModel.fromJson(
                entry.key,
                Map<String, dynamic>.from(entry.value),
              ),
            )
            .toList();

        tasks.sort((a, b) => b.createdAt.compareTo(a.createdAt));
        return tasks;
      } else {
        throw Exception('Failed to fetch tasks: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching tasks: $e');
    }
  }

  Future<TaskModel> addTask({
    required String title,
    required String description,
  }) async {
    try {
      final newTask = TaskModel(
        id: '',
        title: title,
        description: description,
        isCompleted: false,
        createdAt: DateTime.now(),
        userId: userId,
      );

      final response = await http.post(
        Uri.parse('$_tasksUrl.json?auth=$idToken'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(newTask.toJson()),
      );

      if (response.statusCode == 200) {
        final responseData = json.decode(response.body);
        final String firebaseKey = responseData['name'];

        return newTask.copyWith(id: firebaseKey);
      } else {
        throw Exception('Failed to add task: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error adding task: $e');
    }
  }

  Future<TaskModel> updateTask(TaskModel task) async {
    try {
      final response = await http.patch(
        Uri.parse('$_tasksUrl/${task.id}.json?auth=$idToken'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(task.toJson()),
      );

      if (response.statusCode == 200) {
        return task;
      } else {
        throw Exception('Failed to update task: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error updating task: $e');
    }
  }

  Future<void> toggleTaskCompletion(String taskId, bool isCompleted) async {
    try {
      final response = await http.patch(
        Uri.parse('$_tasksUrl/$taskId.json?auth=$idToken'),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({'isCompleted': isCompleted}),
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to toggle task: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error toggling task: $e');
    }
  }

  Future<void> deleteTask(String taskId) async {
    try {
      final response = await http.delete(
        Uri.parse('$_tasksUrl/$taskId.json?auth=$idToken'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to delete task: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error deleting task: $e');
    }
  }
}
