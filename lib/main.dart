import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart' as intl;
import 'package:provider/provider.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:myapp/settings_provider.dart';
import 'package:myapp/settings_screen.dart';

// =============================================================================
// 1. MODELS (نماذج البيانات)
// =============================================================================

enum TaskType { routine, medicine, appointment }

class TaskModel {
  final int? id;
  final String title;
  final String? description;
  final DateTime time;
  final TaskType type;
  final bool isCompleted;

  TaskModel({
    this.id,
    required this.title,
    this.description,
    required this.time,
    required this.type,
    this.isCompleted = false,
  });

  // إنشاء نسخة معدلة من الكائن
  TaskModel copyWith({
    int? id,
    String? title,
    String? description,
    DateTime? time,
    TaskType? type,
    bool? isCompleted,
  }) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      time: time ?? this.time,
      type: type ?? this.type,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }
}

// =============================================================================
// 2. DATABASE HELPER (محاكاة قاعدة البيانات)
// =============================================================================

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  DatabaseHelper._init();

  // قائمة وهمية في الذاكرة (بديلة لـ SQLite للتوافق مع DartPad)
  final List<TaskModel> _inMemoryTasks = [];
  int _nextId = 1;

  Future<int> create(TaskModel task) async {
    final TaskModel taskWithId = task.copyWith(id: _nextId++);
    _inMemoryTasks.add(taskWithId);
    return taskWithId.id!;
  }

  Future<List<TaskModel>> readAllTasks() async {
    // ترتيب المهام حسب الوقت
    _inMemoryTasks.sort((a, b) => a.time.compareTo(b.time));
    return List.from(_inMemoryTasks);
  }

  Future<int> update(TaskModel task) async {
    final index = _inMemoryTasks.indexWhere((t) => t.id == task.id);
    if (index != -1) {
      _inMemoryTasks[index] = task;
      return 1;
    }
    return 0;
  }

  Future<int> delete(int id) async {
    final index = _inMemoryTasks.indexWhere((t) => t.id == id);
    if (index != -1) {
      _inMemoryTasks.removeAt(index);
      return 1;
    }
    return 0;
  }
}

// =============================================================================
// 3. NOTIFICATION SERVICE (خدمة الإشعارات)
// =============================================================================

class NotificationService {
  static final NotificationService _notificationService = NotificationService._internal();

  factory NotificationService() {
    return _notificationService;
  }

  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    final AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    final DarwinInitializationSettings initializationSettingsDarwin =
        DarwinInitializationSettings();

    final InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
      iOS: initializationSettingsDarwin,
    );

    await flutterLocalNotificationsPlugin.initialize(initializationSettings);

    // Request notification permissions for Android 13+ and iOS
    await requestPermissions();

  }

  Future<void> requestPermissions() async {
    final androidPlugin = flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.requestNotificationsPermission();
    }

    await flutterLocalNotificationsPlugin
        .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(
          alert: true,
          badge: true,
          sound: true,
        );
  }

  Future<void> scheduleNotification(int id, String title, String body, DateTime scheduledTime) async {
    if (scheduledTime.isBefore(DateTime.now())) return;

    await flutterLocalNotificationsPlugin.zonedSchedule(
      id,
      title,
      body,
      tz.TZDateTime.from(scheduledTime, tz.local),
      NotificationDetails(
        android: AndroidNotificationDetails(
          'life_tracker_channel',
          'التنبيهات اليومية',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  Future<void> cancelNotification(int id) async {
    await flutterLocalNotificationsPlugin.cancel(id);
  }
}

// =============================================================================
// 4. PROVIDER (إدارة الحالة)
// =============================================================================

class TaskProvider with ChangeNotifier {
  List<TaskModel> _tasks = [];
  bool _isLoading = true;

  List<TaskModel> get tasks => _tasks;
  bool get isLoading => _isLoading;

  List<TaskModel> get routineTasks => _tasks.where((t) => t.type == TaskType.routine).toList();
  List<TaskModel> get medicineTasks => _tasks.where((t) => t.type == TaskType.medicine).toList();
  List<TaskModel> get appointmentTasks => _tasks.where((t) => t.type == TaskType.appointment).toList();

  TaskProvider() {
    _fetchTasks();
  }

  Future<void> _fetchTasks() async {
    _isLoading = true;
    notifyListeners();
    _tasks = await DatabaseHelper.instance.readAllTasks();
    _isLoading = false;
    notifyListeners();
  }

  // إضافة مهمة جديدة
  Future<void> addTask(String title, String? desc, DateTime time, TaskType type) async {
    final newTask = TaskModel(
      title: title,
      description: desc,
      time: time,
      type: type,
    );

    final id = await DatabaseHelper.instance.create(newTask);
    
    // جدولة الإشعار
    await NotificationService().scheduleNotification(
      id, 
      _getTypeName(type), 
      'حان موعد: $title', 
      time
    );

    await _fetchTasks();
  }

  // تحديث مهمة موجودة
  Future<void> updateTask(TaskModel task) async {
    await DatabaseHelper.instance.update(task);
    
    // إعادة جدولة الإشعار (إلغاء القديم وإنشاء جديد بالوقت الجديد)
    await NotificationService().cancelNotification(task.id!);
    if (!task.isCompleted) {
       await NotificationService().scheduleNotification(
        task.id!, 
        _getTypeName(task.type), 
        'تذكير معدل: ${task.title}', 
        task.time
      );
    }

    await _fetchTasks();
  }

  Future<void> toggleComplete(TaskModel task) async {
    final updatedTask = task.copyWith(isCompleted: !task.isCompleted);
    await DatabaseHelper.instance.update(updatedTask);

    if (updatedTask.isCompleted) {
      await NotificationService().cancelNotification(task.id!);
    } else {
      await NotificationService().scheduleNotification(
          task.id!, _getTypeName(task.type), 'تذكير: ${task.title}', task.time);
    }
    await _fetchTasks();
  }

  Future<void> deleteTask(int id) async {
    await DatabaseHelper.instance.delete(id);
    await NotificationService().cancelNotification(id);
    await _fetchTasks();
  }

  String _getTypeName(TaskType type) {
    switch (type) {
      case TaskType.routine: return "روتين";
      case TaskType.medicine: return "دواء";
      case TaskType.appointment: return "موعد";
    }
  }

  IconData _getTypeIcon(TaskType type) {
    switch (type) {
      case TaskType.routine: return Icons.loop;
      case TaskType.medicine: return Icons.medication;
      case TaskType.appointment: return Icons.event;
    }
  }
}

// =============================================================================
// 5. UI (واجهة المستخدم)
// =============================================================================

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tz.initializeTimeZones();
  await NotificationService().init();

  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TaskProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SettingsProvider>(
      builder: (context, settingsProvider, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'مدير حياتي',
          themeMode: settingsProvider.themeMode,
          // دعم اللغة العربية
          builder: (context, child) {
            return Directionality(textDirection: TextDirection.rtl, child: child!);
          },
          theme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF00695C), // Teal
              primary: const Color(0xFF00695C),
              secondary: const Color(0xFFE65100), // Orange
              tertiary: const Color(0xFF4DB6AC),
              surface: Colors.white,
              background: const Color(0xFFF5F5F5),
              brightness: Brightness.light,
            ),
            textTheme: GoogleFonts.cairoTextTheme(),
            appBarTheme: AppBarTheme(
              centerTitle: true,
              backgroundColor: const Color(0xFF00695C),
              foregroundColor: Colors.white,
              titleTextStyle: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            cardTheme: CardThemeData(
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
            ),
            floatingActionButtonTheme: FloatingActionButtonThemeData(
              backgroundColor: const Color(0xFFE65100),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.grey.shade100,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF00695C), width: 2)),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF00695C),
              primary: const Color(0xFF00695C),
              secondary: const Color(0xFFE65100),
              tertiary: const Color(0xFF4DB6AC),
              surface: const Color(0xFF121212),
              brightness: Brightness.dark,
            ),
            textTheme: GoogleFonts.cairoTextTheme(
              Theme.of(context).primaryTextTheme.apply(bodyColor: Colors.white, displayColor: Colors.white),
            ),
            appBarTheme: AppBarTheme(
              centerTitle: true,
              backgroundColor: const Color(0xFF1F1F1F),
              foregroundColor: Colors.white,
              titleTextStyle: GoogleFonts.cairo(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            cardTheme: CardThemeData(
              color: const Color(0xFF1E1E1E),
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
            ),
            floatingActionButtonTheme: FloatingActionButtonThemeData(
              backgroundColor: const Color(0xFFE65100),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
            inputDecorationTheme: InputDecorationTheme(
              filled: true,
              fillColor: Colors.grey.shade800,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
              focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF4DB6AC), width: 2)),
              contentPadding: const EdgeInsets.all(16),
            ),
          ),
          home: const HomePage(),
        );
      },
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: const Text('المساعد الشخصي'),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SettingsScreen()),
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Theme.of(context).colorScheme.secondary,
          indicatorWeight: 4,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold),
          tabs: const [
            Tab(icon: Icon(Icons.loop), text: 'روتين'),
            Tab(icon: Icon(Icons.medication), text: 'أدوية'),
            Tab(icon: Icon(Icons.event), text: 'مواعيد'),
          ],
        ),
      ),
      body: Consumer<TaskProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          return TabBarView(
            controller: _tabController,
            children: [
              TasksList(tasks: provider.routineTasks, type: TaskType.routine),
              TasksList(tasks: provider.medicineTasks, type: TaskType.medicine),
              TasksList(tasks: provider.appointmentTasks, type: TaskType.appointment),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showTaskDialog(context),
        child: const Icon(Icons.add),
      ),
    );
  }

  void _showTaskDialog(BuildContext context, {TaskModel? taskToEdit}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: AddTaskForm(taskToEdit: taskToEdit),
        ),
      ),
    );
  }
}

class TasksList extends StatelessWidget {
  final List<TaskModel> tasks;
  final TaskType type;

  const TasksList({super.key, required this.tasks, required this.type});

  @override
  Widget build(BuildContext context) {
    if (tasks.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 80, color: Colors.grey.shade400),
            const SizedBox(height: 16),
            Text('لا توجد مهام هنا', style: GoogleFonts.cairo(color: Colors.grey.shade600, fontSize: 18)),
          ],
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 12, bottom: 80),
      itemCount: tasks.length,
      itemBuilder: (context, index) => TaskCardWidget(task: tasks[index]),
    );
  }
}

class TaskCardWidget extends StatelessWidget {
  final TaskModel task;

  const TaskCardWidget({super.key, required this.task});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<TaskProvider>(context, listen: false);
    final colorScheme = Theme.of(context).colorScheme;
    final isLate = task.time.isBefore(DateTime.now()) && !task.isCompleted;

    return Dismissible(
      key: ValueKey(task.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerLeft,
        padding: const EdgeInsets.only(left: 20),
        margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
        decoration: BoxDecoration(
          color: colorScheme.error,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (direction) async {
        return await showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text('حذف المهمة', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            content: Text('هل أنت متأكد؟', style: GoogleFonts.cairo()),
            actions: [
              TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true), 
                child: Text('حذف', style: GoogleFonts.cairo(color: Colors.red))
              ),
            ],
          ),
        );
      },
      onDismissed: (_) => provider.deleteTask(task.id!),
      child: GestureDetector(
        onLongPress: () {
          // فتح نافذة التعديل عند الضغط المطول
           // نحتاج للوصول للدالة الموجودة في State الخاص بـ HomePage
           // الحل الأبسط هنا هو إعادة استخدام الكود أو تمرير callback
           // سأستخدم طريقة simple للوصول:
           showModalBottomSheet(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (ctx) => Padding(
                padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
                child: Container(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: AddTaskForm(taskToEdit: task), // نمرر المهمة للتعديل
                ),
              ),
            );
        },
        child: Card(
          color: task.isCompleted ? Colors.grey.shade50 : Theme.of(context).cardTheme.color,
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                // زر الإتمام
                InkWell(
                  onTap: () => provider.toggleComplete(task),
                  child: Container(
                    width: 45, height: 45,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: task.isCompleted ? colorScheme.tertiary : Colors.grey.shade100,
                      border: task.isCompleted ? null : Border.all(color: Colors.grey.shade300),
                    ),
                    child: task.isCompleted 
                      ? const Icon(Icons.check, color: Colors.white)
                      : Icon(provider._getTypeIcon(task.type), color: colorScheme.primary.withAlpha(128)),
                  ),
                ),
                const SizedBox(width: 16),
                // التفاصيل
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        task.title,
                        style: GoogleFonts.cairo(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          decoration: task.isCompleted ? TextDecoration.lineThrough : null,
                          color: task.isCompleted ? Colors.grey : null,
                        ),
                      ),
                      if (task.description != null && task.description!.isNotEmpty)
                        Text(
                          task.description!,
                          style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey.shade600),
                          maxLines: 1, overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(Icons.access_time, size: 14, color: isLate ? Colors.red : Colors.grey),
                          const SizedBox(width: 4),
                          Text(
                            intl.DateFormat('yyyy/MM/dd hh:mm a').format(task.time),
                            style: GoogleFonts.cairo(
                              fontSize: 12, 
                              color: isLate ? Colors.red : Colors.grey.shade700,
                              fontWeight: isLate ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================================
// 6. ADD/EDIT TASK FORM (نموذج الإضافة والتعديل)
// =============================================================================

class AddTaskForm extends StatefulWidget {
  final TaskModel? taskToEdit;
  const AddTaskForm({super.key, this.taskToEdit});

  @override
  State<AddTaskForm> createState() => _AddTaskFormState();
}

class _AddTaskFormState extends State<AddTaskForm> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _titleController;
  late TextEditingController _descController;
  
  late DateTime _selectedDate;
  late TimeOfDay _selectedTime;
  late TaskType _selectedType;

  @override
  void initState() {
    super.initState();
    // إذا كان تعديل، نملأ البيانات من المهمة، وإلا نستخدم القيم الافتراضية
    final t = widget.taskToEdit;
    _titleController = TextEditingController(text: t?.title ?? '');
    _descController = TextEditingController(text: t?.description ?? '');
    _selectedDate = t?.time ?? DateTime.now();
    _selectedTime = t != null ? TimeOfDay.fromDateTime(t.time) : TimeOfDay.now();
    _selectedType = t?.type ?? TaskType.routine;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isEdit = widget.taskToEdit != null;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isEdit ? 'تعديل المهمة' : 'مهمة جديدة',
              style: GoogleFonts.cairo(fontSize: 22, fontWeight: FontWeight.bold, color: colorScheme.primary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'العنوان', prefixIcon: Icon(Icons.title)),
              validator: (v) => v!.isEmpty ? 'مطلوب' : null,
            ),
            const SizedBox(height: 16),
            
            TextFormField(
              controller: _descController,
              decoration: const InputDecoration(labelText: 'ملاحظات', prefixIcon: Icon(Icons.description)),
              maxLines: 2,
            ),
            const SizedBox(height: 20),
            
            // اختيار النوع
            Text('النوع:', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              children: TaskType.values.map((type) {
                final isSelected = _selectedType == type;
                return Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() => _selectedType = type),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                      decoration: BoxDecoration(
                        color: isSelected ? colorScheme.secondary : Colors.grey.shade200,
                        borderRadius: BorderRadius.circular(10),
                        border: isSelected ? null : Border.all(color: Colors.grey.shade300),
                      ),
                      child: Column(
                        children: [
                          Icon(
                            Provider.of<TaskProvider>(context, listen: false)._getTypeIcon(type),
                            color: isSelected ? Colors.white : Colors.grey,
                            size: 20,
                          ),
                          Text(
                            Provider.of<TaskProvider>(context, listen: false)._getTypeName(type),
                            style: GoogleFonts.cairo(
                              color: isSelected ? Colors.white : Colors.grey,
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            
            // اختيار التاريخ والوقت
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime.now().subtract(const Duration(days: 365)), // السماح بتعديل تواريخ قديمة
                        lastDate: DateTime(2100),
                      );
                      if (picked != null) setState(() => _selectedDate = picked);
                    },
                    icon: const Icon(Icons.calendar_today),
                    label: Text(intl.DateFormat('MM/dd').format(_selectedDate)),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      final picked = await showTimePicker(context: context, initialTime: _selectedTime);
                      if (picked != null) setState(() => _selectedTime = picked);
                    },
                    icon: const Icon(Icons.access_time),
                    label: Text(_selectedTime.format(context)),
                    style: OutlinedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 14)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 32),
            
            ElevatedButton(
              onPressed: _saveTask,
              style: ElevatedButton.styleFrom(
                backgroundColor: colorScheme.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: Text(isEdit ? 'حفظ التعديلات' : 'إنشاء المهمة', style: GoogleFonts.cairo(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
      ),
    );
  }

  void _saveTask() {
    if (_formKey.currentState!.validate()) {
      final dateTime = DateTime(
        _selectedDate.year, _selectedDate.month, _selectedDate.day,
        _selectedTime.hour, _selectedTime.minute,
      );

      final provider = Provider.of<TaskProvider>(context, listen: false);

      if (widget.taskToEdit == null) {
        // إضافة جديد
        provider.addTask(_titleController.text, _descController.text, dateTime, _selectedType);
      } else {
        // تحديث الحالي
        final updatedTask = widget.taskToEdit!.copyWith(
          title: _titleController.text,
          description: _descController.text,
          time: dateTime,
          type: _selectedType,
        );
        provider.updateTask(updatedTask);
      }

      Navigator.pop(context);
    }
  }
}
