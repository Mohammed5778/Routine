
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:provider/provider.dart';
import 'package:myapp/main.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  late String _motivationalQuote;

  final List<String> _quotes = [
    "ابدأ من حيث أنت. استخدم ما لديك. افعل ما تستطيع. - آرثر آش",
    "النجاح هو مجموع الجهود الصغيرة التي تتكرر يومًا بعد يوم. - روبرت كولير",
    "الطريق إلى النجاح دائمًا قيد الإنشاء. - ليلي توملين",
    "لا تخف من التخلي عن الجيد للحصول على الأفضل. - جون د. روكفلر",
    "الانضباط هو الجسر بين الأهداف والإنجاز. - جيم رون",
    "أفضل طريقة للبدء هي التوقف عن الحديث والبدء في العمل. - والت ديزني",
    "أنت أقوى مما تعتقد، وأكثر قدرة مما تتخيل.",
    "كل إنجاز يبدأ بقرار المحاولة.",
    "لا تنتظر الفرصة، بل اصنعها.",
  ];

  @override
  void initState() {
    super.initState();
    _changeQuote();
  }

  void _changeQuote() {
    setState(() {
      _motivationalQuote = _quotes[Random().nextInt(_quotes.length)];
    });
  }

  @override
  Widget build(BuildContext context) {
    final taskProvider = Provider.of<TaskProvider>(context);
    final tasks = taskProvider.tasks;

    final completedTasks = tasks.where((task) => task.isCompleted).length;
    final pendingTasks = tasks.length - completedTasks;
    final totalTasks = tasks.length;
    final completionPercentage = totalTasks > 0 ? (completedTasks / totalTasks) : 0.0;

    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 20),
            Text(
              'إحصائيات إنجازك',
              style: GoogleFonts.cairo(
                fontSize: 26, 
                fontWeight: FontWeight.bold, 
                color: colorScheme.primary
              ),
            ),
            const SizedBox(height: 30),
            
            // Circular Progress Indicator
            CircularPercentIndicator(
              radius: 120.0,
              lineWidth: 18.0,
              percent: completionPercentage,
              center: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "${(completionPercentage * 100).toStringAsFixed(1)}%",
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 48.0, color: colorScheme.primary),
                  ),
                  Text(
                    "مكتمل",
                    style: GoogleFonts.cairo(fontSize: 18.0, color: Colors.grey.shade600),
                  ),
                ],
              ),
              circularStrokeCap: CircularStrokeCap.round,
              progressColor: colorScheme.tertiary,
              backgroundColor: Colors.grey.shade200,
              animation: true,
              animationDuration: 1200,
            ),
            const SizedBox(height: 40),
            
            // Stats Cards
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildStatCard(context, 'المهام المكتملة', completedTasks.toString(), Icons.check_circle_outline, colorScheme.tertiary),
                _buildStatCard(context, 'المهام المتبقية', pendingTasks.toString(), Icons.hourglass_top, colorScheme.secondary),
              ],
            ),
            const SizedBox(height: 40),

            // Motivational Quote Section
            _buildQuoteCard(context),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.4,
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 10),
            Text(
              value,
              style: GoogleFonts.cairo(fontSize: 32, fontWeight: FontWeight.bold, color: Theme.of(context).textTheme.bodyLarge?.color),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: GoogleFonts.cairo(fontSize: 14, color: Colors.grey.shade600),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuoteCard(BuildContext context) {
    return GestureDetector(
      onTap: _changeQuote,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Icon(Icons.format_quote, size: 30, color: Colors.grey.shade400),
              const SizedBox(height: 12),
              Text(
                _motivationalQuote,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(fontSize: 17, fontStyle: FontStyle.italic, color: Theme.of(context).textTheme.bodyMedium?.color),
              ),
              const SizedBox(height: 16),
              Text(
                '- اضغط لتغيير الاقتباس -',
                style: GoogleFonts.cairo(fontSize: 12, color: Colors.grey.shade500),
              )
            ],
          ),
        ),
      ),
    );
  }
}
