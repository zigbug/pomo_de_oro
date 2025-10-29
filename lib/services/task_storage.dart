import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/task.dart';

class TaskStorage {
  static const String _tasksKey = 'tasks';

  static Future<void> saveTasks(List<Task> tasks) async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final tasksJson = tasks.map((task) => _taskToJson(task)).toList();
    await prefs.setStringList(_tasksKey, tasksJson);
  }

  static Future<List<Task>> loadTasks() async {
    final SharedPreferences prefs = await SharedPreferences.getInstance();
    final tasksJson = prefs.getStringList(_tasksKey) ?? [];
    return tasksJson.map((json) => _taskFromJson(json)).toList();
  }

  static String _taskToJson(Task task) {
    return jsonEncode({
      'id': task.id,
      'title': task.title,
      'description': task.description,
      'isCompleted': task.isCompleted,
      'isSelectedForToday': task.isSelectedForToday,
      'estimatedPomodoros': task.estimatedPomodoros,
    });
  }

  static Task _taskFromJson(String jsonString) {
    final Map<String, dynamic> json = jsonDecode(jsonString);
    return Task(
      id: json['id'],
      title: json['title'],
      description: json['description'],
      isCompleted: json['isCompleted'] ?? false,
      isSelectedForToday: json['isSelectedForToday'] ?? false,
      estimatedPomodoros: json['estimatedPomodoros'] ?? 1,
    );
  }
}
