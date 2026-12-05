import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/homework.dart';

class SupabaseService {
  static final SupabaseService instance = SupabaseService._init();
  final SupabaseClient _client = Supabase.instance.client;

  SupabaseService._init();

  Homework _fromSupabaseRow(Map<String, dynamic> row) {
    return Homework(
      id: (row['id'] as num?)?.toInt(),
      title: row['title'] as String,
      subject: row['subject'] as String,
      dueDate: row['due_date'] as String,
      notifyDate: row['notify_date'] as String?,
      isCompleted: row['is_completed'] as bool? ?? false,
    );
  }

  Map<String, dynamic> _toSupabaseRow(Homework homework, {bool includeId = false}) {
    final map = <String, dynamic>{
      'title': homework.title,
      'subject': homework.subject,
      'due_date': homework.dueDate,
      'notify_date': homework.notifyDate,
      'is_completed': homework.isCompleted,
    };
    if (includeId && homework.id != null) {
      map['id'] = homework.id;
    }
    return map;
  }

  Future<List<Homework>> getAllHomeworks() async {
    final rows = await _client
        .from('homeworks')
        .select()
        .order('is_completed', ascending: true)
        .order('due_date', ascending: true);

    return rows
        .map<Homework>(
          (e) => _fromSupabaseRow(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  Future<Homework> insertHomework(Homework homework) async {
    final inserted = await _client
        .from('homeworks')
        .insert(_toSupabaseRow(homework))
        .select()
        .single();

    return _fromSupabaseRow(inserted);
  }

  Future<void> updateHomework(Homework homework) async {
    if (homework.id == null) return;
    await _client
        .from('homeworks')
        .update(_toSupabaseRow(homework))
        .eq('id', homework.id!);
  }

  Future<void> deleteHomework(int id) async {
    await _client.from('homeworks').delete().eq('id', id);
  }
}