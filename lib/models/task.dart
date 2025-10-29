class Task {
  final String id;
  final String title;
  final String description;
  bool isCompleted;
  bool isSelectedForToday;
  int estimatedPomodoros;

  Task({
    required this.id,
    required this.title,
    this.description = '',
    this.isCompleted = false,
    this.isSelectedForToday = false,
    this.estimatedPomodoros = 1,
  });

  Task copyWith({
    String? id,
    String? title,
    String? description,
    bool? isCompleted,
    bool? isSelectedForToday,
    int? estimatedPomodoros,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      isCompleted: isCompleted ?? this.isCompleted,
      isSelectedForToday: isSelectedForToday ?? this.isSelectedForToday,
      estimatedPomodoros: estimatedPomodoros ?? this.estimatedPomodoros,
    );
  }
}
