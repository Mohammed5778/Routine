
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

// هذا الـ enum يجب أن يكون هنا لكي يتمكن الـ aJson و fromJson من استخدامه
enum TaskType { routine, medicine, appointment }

class Task {
  final String id;
  String title;
  String? description;
  DateTime time;
  TaskType type;
  bool isCompleted;

  Task({
    required this.id,
    required this.title,
    this.description,
    required this.time,
    required this.type,
    this.isCompleted = false,
  });

  // تحويل الكائن إلى Json
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'description': description,
        'time': time.toIso8601String(), // أفضل لتخزين التاريخ والوقت
        'type': type.toString(), // تحويل الـ enum إلى نص
        'isCompleted': isCompleted,
      };

  // إنشاء كائن من Json
  factory Task.fromJson(Map<String, dynamic> json) => Task(
        id: json['id'],
        title: json['title'],
        description: json['description'],
        time: DateTime.parse(json['time']), // تحويل النص إلى تاريخ ووقت
        type: TaskType.values.firstWhere((e) => e.toString() == json['type']), // تحويل النص إلى enum
        isCompleted: json['isCompleted'],
      );

   Task copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? time,
    TaskType? type,
    bool? isCompleted,
  }) {
    return Task(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      time: time ?? this.time,
      type: type ?? this.type,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

class StorageService {
  static const _tasksKey = 'tasks_v2'; // تم تغيير المفتاح لضمان عدم التعارض مع البيانات القديمة

  Future<void> saveTasks(List<Task> tasks) async {
    final prefs = await SharedPreferences.getInstance();
    final tasksJson = tasks.map((task) => task.toJson()).toList();
    await prefs.setString(_tasksKey, jsonEncode(tasksJson));
  }

  Future<List<Task>> loadTasks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final tasksJson = prefs.getString(_tasksKey);
      if (tasksJson == null) {
        return [];
      }
      final tasksList = jsonDecode(tasksJson) as List;
      return tasksList.map((taskJson) => Task.fromJson(taskJson)).toList();
    } catch (e) {
      // في حالة وجود أي خطأ في قراءة البيانات (مثلاً تلفها)، نعيد قائمة فارغة
      // يمكنك هنا إضافة نظام تسجيل أخطاء أكثر تطورًا
      return [];
    }
  }
}
