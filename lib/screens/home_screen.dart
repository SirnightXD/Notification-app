import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/homework.dart';
import '../services/notification_service.dart';
import '../services/supabase_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Homework> _homeworks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _refreshHomeworks();
  }

  Future<void> _refreshHomeworks() async {
    setState(() => _isLoading = true);
    try {
      final data = await SupabaseService.instance.getAllHomeworks();
      if (!mounted) return;
      setState(() {
        _homeworks = data;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('โหลดข้อมูลจาก Supabase ไม่สำเร็จ: $e')),
      );
    }
  }

  String _formatDateTime(String isoString) {
    final dt = DateTime.tryParse(isoString);
    if (dt == null) return isoString;
    return DateFormat('d MMM y, HH:mm').format(dt);
  }

  Future<void> _toggleCompleted(Homework item) async {
    final updated = item.copyWith(isCompleted: !item.isCompleted);
    await SupabaseService.instance.updateHomework(updated);
    if (updated.isCompleted && updated.id != null) {
      await NotificationService.instance.cancelNotification(updated.id!);
    } else if (!updated.isCompleted &&
        updated.id != null &&
        updated.notifyDate != null) {
      final notifyDt = DateTime.tryParse(updated.notifyDate!);
      if (notifyDt != null && notifyDt.isAfter(DateTime.now())) {
        await NotificationService.instance.scheduleHomeworkNotification(
          id: updated.id!,
          title: updated.title,
          subject: updated.subject,
          scheduledTime: notifyDt,
        );
      }
    }
    await _refreshHomeworks();
  }

  Future<void> _deleteHomework(Homework item) async {
    if (item.id == null) return;
    await NotificationService.instance.cancelNotification(item.id!);
    await SupabaseService.instance.deleteHomework(item.id!);
    await _refreshHomeworks();
  }

  Future<void> _showAddHomeworkDialog() async {
    final titleController = TextEditingController();
    final subjectController = TextEditingController();
    DateTime dueDate = DateTime.now().add(const Duration(days: 1));
    DateTime? notifyDate = DateTime.now().add(const Duration(hours: 1));

    Future<DateTime?> pickDateTime(DateTime initial) async {
      final date = await showDatePicker(
        context: context,
        initialDate: initial,
        firstDate: DateTime.now().subtract(const Duration(days: 1)),
        lastDate: DateTime(2100),
      );
      if (date == null || !mounted) return null;

      final time = await showTimePicker(
        context: context,
        initialTime: TimeOfDay.fromDateTime(initial),
      );
      if (time == null) return null;

      return DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
    }

    await showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('เพิ่มการบ้านใหม่'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'ชื่องาน / รายละเอียด',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: subjectController,
                      decoration: const InputDecoration(
                        labelText: 'ชื่อวิชา',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.event),
                      title: const Text('กำหนดส่ง'),
                      subtitle: Text(
                        DateFormat('d MMM y, HH:mm').format(dueDate),
                      ),
                      onTap: () async {
                        final picked = await pickDateTime(dueDate);
                        if (picked != null) {
                          setDialogState(() => dueDate = picked);
                        }
                      },
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.notifications_active),
                      title: const Text('เวลาแจ้งเตือน'),
                      subtitle: Text(
                        notifyDate != null
                            ? DateFormat('d MMM y, HH:mm').format(notifyDate!)
                            : 'ไม่แจ้งเตือน',
                      ),
                      trailing: notifyDate != null
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                setDialogState(() => notifyDate = null);
                              },
                            )
                          : null,
                      onTap: () async {
                        final picked =
                            await pickDateTime(notifyDate ?? DateTime.now());
                        if (picked != null) {
                          setDialogState(() => notifyDate = picked);
                        }
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('ยกเลิก'),
                ),
                FilledButton(
                  onPressed: () async {
                    final title = titleController.text.trim();
                    final subject = subjectController.text.trim();
                    if (title.isEmpty || subject.isEmpty) return;

                    final newItem = Homework(
                      title: title,
                      subject: subject,
                      dueDate: dueDate.toIso8601String(),
                      notifyDate: notifyDate?.toIso8601String(),
                    );

                    final created =
                        await SupabaseService.instance.insertHomework(newItem);

                    if (notifyDate != null && created.id != null) {
                      await NotificationService.instance
                          .scheduleHomeworkNotification(
                        id: created.id!,
                        title: title,
                        subject: subject,
                        scheduledTime: notifyDate!,
                      );
                    }

                    if (context.mounted) Navigator.pop(context);
                    await _refreshHomeworks();
                  },
                  child: const Text('บันทึก'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('แจ้งเตือนการบ้าน'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _homeworks.isEmpty
              ? const Center(
                  child: Text(
                    'ยังไม่มีรายการการบ้าน\nกดปุ่ม + เพื่อเพิ่มงานใหม่',
                    textAlign: TextAlign.center,
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: _homeworks.length,
                  itemBuilder: (context, index) {
                    final item = _homeworks[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: Checkbox(
                          value: item.isCompleted,
                          onChanged: (_) => _toggleCompleted(item),
                        ),
                        title: Text(
                          item.title,
                          style: TextStyle(
                            decoration: item.isCompleted
                                ? TextDecoration.lineThrough
                                : null,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('วิชา: ${item.subject}'),
                            Text('ส่ง: ${_formatDateTime(item.dueDate)}'),
                            if (item.notifyDate != null)
                              Text(
                                'เตือน: ${_formatDateTime(item.notifyDate!)}',
                              ),
                          ],
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => _deleteHomework(item),
                        ),
                      ),
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddHomeworkDialog,
        child: const Icon(Icons.add),
      ),
    );
  }
}