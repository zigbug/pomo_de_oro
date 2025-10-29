import 'package:flutter/material.dart';
import '../models/task.dart';

class PomodoroPlanningScreen extends StatefulWidget {
  final List<Task> todayTasks;
  final Function(List<Task>) onTasksUpdated;
  final Function() onStartTimer;

  const PomodoroPlanningScreen({
    Key? key,
    required this.todayTasks,
    required this.onTasksUpdated,
    required this.onStartTimer,
  }) : super(key: key);

  @override
  _PomodoroPlanningScreenState createState() => _PomodoroPlanningScreenState();
}

class _PomodoroPlanningScreenState extends State<PomodoroPlanningScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Планирование Pomodoro'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: widget.todayTasks.isEmpty
          ? const Center(
              child: Text(
                'Нет задач на сегодня. Выберите задачи на главном экране.',
              ),
            )
          : ListView.builder(
              itemCount: widget.todayTasks.length,
              itemBuilder: (context, index) {
                final task = widget.todayTasks[index];
                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          task.title,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text('Описание: ${task.description}'),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Text('Требуется Pomodoro: '),
                            DropdownButton<int>(
                              key: ValueKey(
                                task.id + task.estimatedPomodoros.toString(),
                              ),
                              value: task.estimatedPomodoros,
                              items: List<DropdownMenuItem<int>>.generate(
                                10,
                                (index) => DropdownMenuItem(
                                  value: index + 1,
                                  child: Text('${index + 1}'),
                                ),
                              ),
                              onChanged: (int? newValue) {
                                if (newValue != null) {
                                  final updatedTask = task.copyWith(
                                    estimatedPomodoros: newValue,
                                  );
                                  final updatedTasks = List<Task>.from(
                                    widget.todayTasks,
                                  );
                                  updatedTasks[index] = updatedTask;
                                  widget.onTasksUpdated(updatedTasks);
                                  setState(() {
                                    widget.todayTasks[index] = updatedTask;
                                  });
                                }
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: widget.todayTasks.isNotEmpty
          ? FloatingActionButton.extended(
              heroTag: 'start_timer_fab',
              onPressed: widget.onStartTimer,
              label: const Text('Запустить таймер'),
              icon: const Icon(Icons.timer),
            )
          : null,
    );
  }
}
