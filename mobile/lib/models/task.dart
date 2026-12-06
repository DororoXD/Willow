class Task {
  final String id;
  final String title;
  final String dueDate;
  final String priority;
  final double size;
  final String status;
  final String? completedDate;

  const Task({
    required this.id,
    required this.title,
    required this.dueDate,
    this.priority = 'medium',
    this.size = 1,
    this.status = 'todo',
    this.completedDate,
  });

  bool get isDone => status == 'done';

  factory Task.fromJson(Map<String, dynamic> j) => Task(
        id: j['id'] as String,
        title: j['title'] as String? ?? '',
        dueDate: j['dueDate'] as String,
        priority: j['priority'] as String? ?? 'medium',
        size: (j['size'] as num?)?.toDouble() ?? 1,
        status: j['status'] as String? ?? 'todo',
        completedDate: j['completedDate'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'dueDate': dueDate,
        'priority': priority,
        'size': size,
      };
}