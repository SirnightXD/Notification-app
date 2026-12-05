class Homework {
  final int? id;
  final String title;
  final String subject;
  final String dueDate; // เก็บเป็น ISO8601 string เช่น "2026-12-06T18:00:00.000"
  final String? notifyDate; // เวลาแจ้งเตือนล่วงหน้า (ถ้ามี)
  final bool isCompleted;

  Homework({
    this.id,
    required this.title,
    required this.subject,
    required this.dueDate,
    this.notifyDate,
    this.isCompleted = false,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'subject': subject,
      'dueDate': dueDate,
      'notifyDate': notifyDate,
      'isCompleted': isCompleted ? 1 : 0,
    };
  }

  factory Homework.fromMap(Map<String, dynamic> map) {
    return Homework(
      id: map['id'] as int?,
      title: map['title'] as String,
      subject: map['subject'] as String,
      dueDate: map['dueDate'] as String,
      notifyDate: map['notifyDate'] as String?,
      isCompleted: (map['isCompleted'] as int? ?? 0) == 1,
    );
  }

  Homework copyWith({
    int? id,
    String? title,
    String? subject,
    String? dueDate,
    String? notifyDate,
    bool? isCompleted,
  }) {
    return Homework(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      dueDate: dueDate ?? this.dueDate,
      notifyDate: notifyDate ?? this.notifyDate,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}