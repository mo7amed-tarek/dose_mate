import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/widgets/animated_glass_card.dart';
import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';
import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/domain/entities/medication.dart';
import 'package:dose_mate/features/medication/presentation/cubit/medication_cubit.dart';
import 'package:dose_mate/features/medication/presentation/cubit/medication_state.dart';
import 'package:dose_mate/features/medication/presentation/cubit/dose_log_cubit.dart';
import 'package:dose_mate/features/medication/presentation/cubit/dose_log_state.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  int _reportsSubTab = 0;
  DateTime _selectedDate = DateTime.now();
  bool _loadingStats = true;

  double _compliance = 0.0;
  int _missedCount = 0;
  int _streak = 0;
  int _totalDoses = 0;
  Map<String, double> _weeklyMap = {};

  List<DateTime> _getWeekDays() {
    final reference = _selectedDate;
    final saturday = reference.subtract(Duration(days: (reference.weekday + 1) % 7));
    return List.generate(7, (i) => saturday.add(Duration(days: i)));
  }

  void _changeSelectedDate(DateTime date) {
    setState(() => _selectedDate = date);
    context.read<DoseLogCubit>().loadLogsForDate(date);
  }

  void _shiftWeek(int days) {
    _changeSelectedDate(_selectedDate.add(Duration(days: days)));
  }

  String _getDayNameArabic(DateTime date) {
    return DateFormat('E', 'ar').format(date);
  }

  Future<void> _loadStats() async {
    setState(() => _loadingStats = true);
    try {
      final results = await Future.wait([
        context.read<DoseLogCubit>().getWeeklyAdherenceRate(),
        context.read<DoseLogCubit>().getWeeklyMissedCount(),
        context.read<DoseLogCubit>().getConsecutiveDays(),
        context.read<DoseLogCubit>().getWeeklyAdherence(),
      ]);
      if (!mounted) return;

      final weeklyMap = results[3] as Map<String, double>;

      final total = await _calcTotalWeeklyDoses();

      if (!mounted) return;
      setState(() {
        _compliance  = results[0] as double;
        _missedCount = results[1] as int;
        _streak      = results[2] as int;
        _weeklyMap   = weeklyMap;
        _totalDoses  = total;
        _loadingStats = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingStats = false);
    }
  }

  Future<int> _calcTotalWeeklyDoses() async {
    int total = 0;
    final now = DateTime.now();
    for (int i = 0; i < 7; i++) {
      final day = DateTime(now.year, now.month, now.day).subtract(Duration(days: i));
      try {
        final logs = await context.read<DoseLogCubit>().getLogsForDate(day);
        total += logs.length;
      } catch (_) {}
    }
    return total;
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DoseLogCubit>().loadLogsForDate(_selectedDate);
      _loadStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(_reportsSubTab == 0 ? 'التقارير والإحصائيات' : 'تاريخ الجرعات'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
              child: Container(
                padding: EdgeInsets.all(4.w),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          setState(() => _reportsSubTab = 0);
                          _loadStats();
                        },
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 8.h),
                          decoration: BoxDecoration(
                            color: _reportsSubTab == 0 ? AppColors.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('الإحصائيات', textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _reportsSubTab == 0 ? Colors.white : AppColors.textSecondary,
                              fontSize: 14.sp,
                              fontWeight: _reportsSubTab == 0 ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _reportsSubTab = 1),
                        child: Container(
                          padding: EdgeInsets.symmetric(vertical: 8.h),
                          decoration: BoxDecoration(
                            color: _reportsSubTab == 1 ? AppColors.primary : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('تاريخ الجرعات', textAlign: TextAlign.center,
                            style: TextStyle(
                              color: _reportsSubTab == 1 ? Colors.white : AppColors.textSecondary,
                              fontSize: 14.sp,
                              fontWeight: _reportsSubTab == 1 ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            Expanded(
              child: _reportsSubTab == 0 ? _buildStatsTab() : _buildDoseHistoryTab(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsTab() {
    if (_loadingStats) {
      return const Center(child: CircularProgressIndicator());
    }

    final keys = _weeklyMap.keys.toList();

    return RefreshIndicator(
      onRefresh: _loadStats,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AnimatedGlassCard(
              padding: EdgeInsets.all(24.w),
              borderRadius: 20,
              child: Column(
                children: [
                  Text('معدل الالتزام الأسبوعي',
                    style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                  ),
                  SizedBox(height: 20.h),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 140.w, height: 140.w,
                        child: CircularProgressIndicator(
                          value: _compliance, strokeWidth: 14.w,
                          backgroundColor: AppColors.border,
                          color: AppColors.primary, strokeCap: StrokeCap.round,
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('${(_compliance * 100).toInt()}%',
                            style: TextStyle(fontSize: 32.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                          ),
                          Text('الالتزام',
                            style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 24.h),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildMiniStat('$_totalDoses', 'إجمالي الجرعات', AppColors.primary),
                      _buildMiniStat('$_streak', 'أيام متتالية', AppColors.success),
                      _buildMiniStat('$_missedCount', 'جرعات فائتة', AppColors.error),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 24.h),
            Text('الالتزام اليومي',
              style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
            ),
            SizedBox(height: 12.h),
            AnimatedGlassCard(
              padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 24.h),
              borderRadius: 20,
              child: SizedBox(
                height: 160.h,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: keys.map((day) {
                    final complianceVal = _weeklyMap[day]!;
                    final isFuture = complianceVal == -1;
                    final heightVal = isFuture ? 0.0 : complianceVal;

                    return Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          isFuture ? '-' : '${(heightVal * 100).toInt()}%',
                          style: TextStyle(fontSize: 10.sp,
                            fontWeight: FontWeight.bold,
                            color: heightVal == 1.0 ? AppColors.primary : AppColors.textSecondary,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Container(
                          width: 22.w,
                          height: 100.h * heightVal,
                          decoration: BoxDecoration(
                            color: isFuture ? Colors.transparent
                                : heightVal == 1.0 ? AppColors.primary
                                : AppColors.primary.withValues(alpha: 0.5),
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                            border: isFuture ? Border.all(color: AppColors.border) : null,
                          ),
                        ),
                        SizedBox(height: 8.h),
                        Text(day,
                          style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDoseHistoryTab() {
    final weekDays = _getWeekDays();
    final monthLabel = DateFormat('MMMM yyyy', 'ar').format(_selectedDate);

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 8.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(icon: Icon(Icons.arrow_back_ios_rounded, size: 18.sp), onPressed: () => _shiftWeek(-7)),
              Text(monthLabel, style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              IconButton(icon: Icon(Icons.arrow_forward_ios_rounded, size: 18.sp), onPressed: () => _shiftWeek(7)),
            ],
          ),
        ),

        Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: weekDays.map((day) {
              final isSelected = day.day == _selectedDate.day &&
                  day.month == _selectedDate.month &&
                  day.year == _selectedDate.year;
              return GestureDetector(
                onTap: () => _changeSelectedDate(day),
                child: Container(
                  width: 44.w, padding: EdgeInsets.symmetric(vertical: 10.h),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    children: [
                      Text(_getDayNameArabic(day),
                        style: TextStyle(fontSize: 11.sp,
                          color: isSelected ? Colors.white : AppColors.textSecondary,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      SizedBox(height: 6.h),
                      Text('${day.day}',
                        style: TextStyle(fontSize: 16.sp,
                          color: isSelected ? Colors.white : AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),

        const Divider(color: AppColors.border),

        Expanded(
          child: BlocBuilder<MedicationCubit, MedicationState>(
            buildWhen: (previous, current) =>
                current is MedicationLoaded || current is MedicationSuccess,
            builder: (context, medState) {
              final activeMeds = medState is MedicationLoaded
                  ? medState.medications
                  : medState is MedicationSuccess
                      ? medState.medications
                      : <Medication>[];

              return BlocBuilder<DoseLogCubit, DoseLogState>(
                buildWhen: (previous, current) => current is DoseLogLoaded,
                builder: (context, logState) {
                  final dayLogs = logState is DoseLogLoaded ? logState.logs : <DoseLogModel>[];

                  final List<ScheduledDoseItem> scheduledItems = [];
                  for (final med in activeMeds) {
                    if (med.startDate.isAfter(_selectedDate) ||
                        (med.endDate != null && med.endDate!.isBefore(_selectedDate))) {
                      continue;
                    }
                    for (final dt in med.doseTimes) {
                      final scheduledTime = DateTime(
                        _selectedDate.year, _selectedDate.month, _selectedDate.day,
                        dt.hour, dt.minute,
                      );
                      final matchingLog = dayLogs.firstWhere(
                        (log) => log.medicationId == med.id &&
                            log.scheduledTime.hour == dt.hour &&
                            log.scheduledTime.minute == dt.minute,
                        orElse: () => DoseLogModel(
                          id: '', medicationId: '',
                          scheduledTime: DateTime(2000),
                          status: DoseStatus.skipped,
                        ),
                      );
                      scheduledItems.add(ScheduledDoseItem(
                        medication: med, doseTime: dt,
                        scheduledDateTime: scheduledTime,
                        log: matchingLog.id.isEmpty ? null : matchingLog,
                      ));
                    }
                  }

                  scheduledItems.sort((a, b) => a.scheduledDateTime.compareTo(b.scheduledDateTime));

                  if (scheduledItems.isEmpty) {
                    return Center(
                      child: Text('لا توجد جرعات مجدولة لهذا اليوم.',
                        style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 10.h),
                    itemCount: scheduledItems.length,
                    itemBuilder: (context, index) {
                      final item = scheduledItems[index];
                      final med = item.medication;
                      final isTaken = item.log?.status == DoseStatus.taken;
                      final isMissed = item.log?.status == DoseStatus.missed ||
                          (item.log == null && item.scheduledDateTime.isBefore(DateTime.now()));

                      final timeStr = DateFormat.jm('ar').format(item.scheduledDateTime);

                      return AnimatedGlassCard(
                        margin: EdgeInsets.only(bottom: 10.h),
                        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
                        borderRadius: 18,
                        onTap: !isTaken && !isMissed
                            ? () {
                                context.read<DoseLogCubit>().logDose(
                                  medicationId: med.id,
                                  scheduledTime: item.scheduledDateTime,
                                  status: DoseStatus.taken,
                                );
                                context.read<MedicationCubit>().loadMedications();
                              }
                            : null,
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(med.name,
                                    style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                  ),
                                  SizedBox(height: 2.h),
                                  Text('$timeStr • ${med.notes ?? ''}',
                                    style: TextStyle(fontSize: 13.sp, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            isTaken
                                ? Container(
                                    padding: EdgeInsets.all(4.w),
                                    decoration: const BoxDecoration(color: Color(0xFFD1FAE5), shape: BoxShape.circle),
                                    child: Icon(Icons.check, color: AppColors.success, size: 20.sp),
                                  )
                                : isMissed
                                    ? Container(
                                        padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                                        decoration: const BoxDecoration(color: Color(0xFFFEE2E2), borderRadius: BorderRadius.all(Radius.circular(12))),
                                        child: Text('فاتت', style: TextStyle(fontSize: 11.sp, color: AppColors.error, fontWeight: FontWeight.bold)),
                                      )
                                    : Container(width: 24.w, height: 24.w,
                                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: AppColors.border, width: 1.5)),
                                      ),
                          ],
                        ),
                      );
                    },
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMiniStat(String value, String label, Color color) {
    return Column(
      children: [
        Text(value,
          style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold, color: color),
        ),
        SizedBox(height: 4.h),
        Text(label,
          style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary),
        ),
      ],
    );
  }
}

class ScheduledDoseItem {
  final Medication medication;
  final DoseTime doseTime;
  final DateTime scheduledDateTime;
  final DoseLogModel? log;

  ScheduledDoseItem({
    required this.medication,
    required this.doseTime,
    required this.scheduledDateTime,
    this.log,
  });
}
