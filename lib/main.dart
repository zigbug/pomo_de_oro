import 'package:flutter/material.dart';
import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'screens/task_list_screen.dart';
import 'screens/pomodoro_planning_screen.dart';
import 'screens/pomodoro_timer_screen.dart';
import 'models/task.dart';
import 'services/task_storage.dart';

// Фоновая задача для обновления таймера
void backgroundTimerCallback() async {
  // Заглушка для фоновой задачи
  // В реальной реализации здесь будет логика обновления таймера
  //
  // ВАЖНО: В текущем проекте вся логика фонового таймера реализована в
  // lib/services/timer_service.dart в функции timerCallback().
  // Эта функция не используется по назначению, так как AndroidAlarmManager
  // требует наличие такой функции в главном файле приложения (main.dart).
  // Фоновые задачи вызываются из других изолятов (isolates), и для
  // корректной работы плагина необходимо наличие этой функции в
  // глобальной области видимости главного файла приложения.
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await AndroidAlarmManager.initialize();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Pomo de Oro',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.orange),
        useMaterial3: true,
      ),
      home: const TaskManagerScreen(),
    );
  }
}

class TaskManagerScreen extends StatefulWidget {
  const TaskManagerScreen({super.key});

  @override
  State<TaskManagerScreen> createState() => _TaskManagerScreenState();
}

class _TaskManagerScreenState extends State<TaskManagerScreen> {
  List<Task> _tasks = [];

  @override
  void initState() {
    super.initState();
    _loadTasks();
  }

  Future<void> _loadTasks() async {
    final tasks = await TaskStorage.loadTasks();
    setState(() {
      _tasks = tasks;
    });
  }

  Future<void> _saveTasks() async {
    await TaskStorage.saveTasks(_tasks);
  }

  void _addTask(Task task) {
    setState(() {
      _tasks.add(task);
    });
    _saveTasks();
  }

  void _updateTask(Task updatedTask) {
    setState(() {
      final index = _tasks.indexWhere((task) => task.id == updatedTask.id);
      if (index != -1) {
        _tasks[index] = updatedTask;
      }
    });
    _saveTasks();
  }

  void _deleteTask(Task task) {
    setState(() {
      _tasks.remove(task);
    });
    _saveTasks();
  }

  List<Task> get _todayTasks {
    return _tasks.where((task) => task.isSelectedForToday).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pomo de Oro'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: const Icon(Icons.timer),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => PomodoroPlanningScreen(
                    todayTasks: _todayTasks,
                    onTasksUpdated: (updatedTasks) {
                      setState(() {
                        for (final updatedTask in updatedTasks) {
                          final index = _tasks.indexWhere(
                            (task) => task.id == updatedTask.id,
                          );
                          if (index != -1) {
                            _tasks[index] = updatedTask;
                          }
                        }
                      });
                      _saveTasks();
                    },
                    onStartTimer: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => PomodoroTimerScreen(
                            tasks: _todayTasks
                                .where((task) => task.estimatedPomodoros > 0)
                                .toList(),
                            onTimerComplete: () {
                              Navigator.pop(context);
                              Navigator.pop(context);
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Все задачи завершены!'),
                                ),
                              );
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: TaskListScreen(
        tasks: _tasks,
        onTaskAdded: _addTask,
        onTaskUpdated: _updateTask,
        onTaskDeleted: _deleteTask,
      ),
    );
  }
}
