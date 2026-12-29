// lib/data/models/task.dart
class Task {
  final int? id;
  final String title;
  final String subject;
  final String lesson;
  final int qty;
  final int doneQty;
  final String day;
  final String start;
  final String end;
  final String priority;
  final String notes;
  final String status;
  final int seconds;
  final int deleted;

  const Task({
    this.id,
    required this.title,
    this.subject = '',
    this.lesson = '',
    this.qty = 1,
    this.doneQty = 0,
    this.day = '',
    this.start = '16:00',
    this.end = '17:00',
    this.priority = 'متوسطة',
    this.notes = '',
    this.status = 'لم تبدأ',
    this.seconds = 0,
    this.deleted = 0,
  });

  int get progressPercent {
    if (qty <= 0) return 0;
    return ((doneQty * 100) / qty).clamp(0, 100).toInt();
  }

  factory Task.fromMap(Map<String, dynamic> m) => Task(
        id: m['id'] as int?,
        title: (m['title'] ?? '') as String,
        subject: (m['subject'] ?? '') as String,
        lesson: (m['lesson'] ?? '') as String,
        qty: (m['qty'] ?? 1) as int,
        doneQty: (m['done_qty'] ?? 0) as int,
        day: (m['day'] ?? '') as String,
        start: (m['start'] ?? '16:00') as String,
        end: (m['end'] ?? '17:00') as String,
        priority: (m['priority'] ?? 'متوسطة') as String,
        notes: (m['notes'] ?? '') as String,
        status: (m['status'] ?? 'لم تبدأ') as String,
        seconds: (m['seconds'] ?? 0) as int,
        deleted: (m['deleted'] ?? 0) as int,
      );

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'title': title,
        'subject': subject,
        'lesson': lesson,
        'qty': qty,
        'done_qty': doneQty,
        'day': day,
        'start': start,
        'end': end,
        'priority': priority,
        'notes': notes,
        'status': status,
        'seconds': seconds,
        'deleted': deleted,
      };

  Task copyWith({
    int? id,
    String? title,
    String? subject,
    String? lesson,
    int? qty,
    int? doneQty,
    String? day,
    String? start,
    String? end,
    String? priority,
    String? notes,
    String? status,
    int? seconds,
    int? deleted,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      lesson: lesson ?? this.lesson,
      qty: qty ?? this.qty,
      doneQty: doneQty ?? this.doneQty,
      day: day ?? this.day,
      start: start ?? this.start,
      end: end ?? this.end,
      priority: priority ?? this.priority,
      notes: notes ?? this.notes,
      status: status ?? this.status,
      seconds: seconds ?? this.seconds,
      deleted: deleted ?? this.deleted,
    );
  }
}