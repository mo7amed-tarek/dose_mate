import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/services/notification_service.dart';
import 'package:dose_mate/core/theme/app_animations.dart';
import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';
import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/domain/entities/medication.dart';
import 'package:dose_mate/features/medication/domain/entities/upcoming_dose.dart';
import 'package:dose_mate/features/medication/presentation/cubit/medication_cubit.dart';
import 'package:dose_mate/features/medication/presentation/cubit/medication_state.dart';
import 'package:dose_mate/features/medication/presentation/cubit/dose_log_cubit.dart';

class AlarmReminderPage extends StatefulWidget {
  const AlarmReminderPage({super.key});

  @override
  State<AlarmReminderPage> createState() => _AlarmReminderPageState();
}

class _AlarmReminderPageState extends State<AlarmReminderPage>
    with WidgetsBindingObserver {
  bool _isProcessingAction = false;
  int _pendingCount = 0;

  @override
  void initState() {
    super.initState();
    NotificationService.isAlarmPageVisible = true;
    WidgetsBinding.instance.addObserver(this);
    _startAlarm();
  }

  @override
  void dispose() {
    _stopAlarm();
    NotificationService.silenceAlarm();
    NotificationService.isAlarmPageVisible = false;
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      NotificationService.silenceAlarm();
    } else if (state == AppLifecycleState.resumed) {
      _startAlarm();
    }
  }

  static const _alarmChannel = MethodChannel('com.dose_mate/alarm');

  void _startAlarm() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    if (Platform.isAndroid) {
      _alarmChannel.invokeMethod('playAlarm').catchError((_) {});
    }
  }

  void _stopAlarm() {
    _alarmChannel.invokeMethod('stopAlarm');
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  Future<void> _cancelNotificationsForDose(Medication med, UpcomingDose dose) async {
    if (med.scheduleType == ScheduleType.daily) {
      for (int i = 0; i < med.doseTimes.length; i++) {
        final dt = med.doseTimes[i];
        if (dt.hour == dose.doseTime.hour && dt.minute == dose.doseTime.minute) {
          final nid = NotificationService.stableNotificationId(med.id, i);
          await NotificationService.cancelAlarmNotification(nid);
          await NotificationService.cancelMedicationRetries(med.id, i);
          await NotificationService.cancelElderlyEscalation(nid);
          break;
        }
      }
    } else {
      await NotificationService.cancelAllNotificationsForMedication(med.id);
    }
  }

  List<UpcomingDose> _getDosesDueNow(List<Medication> medications, {String? forceMedicationId}) {
    if (medications.isEmpty) return [];
    final now = DateTime.now();
    final snoozed = context.read<DoseLogCubit>().snoozedDoses;
    final dueList = <UpcomingDose>[];

    if (forceMedicationId != null && forceMedicationId.isNotEmpty) {
      try {
        final med = medications.firstWhere((m) => m.id == forceMedicationId);
        if (med.isActive && !med.isExpired && med.isScheduledToday) {
          for (final dt in med.doseTimes) {
            final todayDose = DateTime(now.year, now.month, now.day, dt.hour, dt.minute);
            final snoozeKey = '${med.id}_${dt.hour}_${dt.minute}';
            final snoozedTime = snoozed[snoozeKey];
            if (snoozedTime != null) {
              final snoozedDiff = snoozedTime.difference(now).inSeconds;
              if (snoozedDiff >= -120) {
                dueList.add(UpcomingDose(medication: med, doseTime: dt, scheduledDateTime: snoozedTime, isSnoozed: true));
              }
            }
            final diff = now.difference(todayDose).inSeconds;
            if (diff >= 0 && diff <= 90) {
              dueList.add(UpcomingDose(medication: med, doseTime: dt, scheduledDateTime: todayDose));
            }
          }
        }
      } catch (_) {}
    }

    for (final med in medications) {
      if (!med.isActive || med.isExpired) continue;
      if (!med.isScheduledToday) continue;
      final alreadyHas = dueList.any((d) => d.medication.id == med.id);
      for (final dt in med.doseTimes) {
        final key = '${med.id}_${dt.hour}_${dt.minute}';
        if (dueList.any((d) => '${d.medication.id}_${d.doseTime.hour}_${d.doseTime.minute}' == key)) continue;

        final todayDose = DateTime(now.year, now.month, now.day, dt.hour, dt.minute);
        final snoozeKey = '${med.id}_${dt.hour}_${dt.minute}';
        final snoozedTime = snoozed[snoozeKey];

        if (snoozedTime != null) {
          final snoozedDiff = snoozedTime.difference(now).inSeconds;
          if (snoozedDiff >= -120) {
            dueList.add(UpcomingDose(medication: med, doseTime: dt, scheduledDateTime: snoozedTime, isSnoozed: true));
            continue;
          }
        }

        if (alreadyHas) continue;
        final diff = now.difference(todayDose).inSeconds;
        if (diff >= 0 && diff <= 90) {
          dueList.add(UpcomingDose(medication: med, doseTime: dt, scheduledDateTime: todayDose));
        }
      }
    }

    dueList.sort((a, b) {
      if (a.isSnoozed && !b.isSnoozed) return -1;
      if (!a.isSnoozed && b.isSnoozed) return 1;
      return a.scheduledDateTime.compareTo(b.scheduledDateTime);
    });

    return dueList;
  }

  Color _parseHexColor(String? hexString) {
    if (hexString == null || hexString.isEmpty) return AppColors.primary;
    try {
      final hex = hexString.replaceAll('#', '');
      return Color(int.parse('FF$hex', radix: 16));
    } catch (_) {
      return AppColors.primary;
    }
  }

  Future<void> _handleTaken(Medication med, UpcomingDose dose) async {
    if (_isProcessingAction) return;
    setState(() => _isProcessingAction = true);
    try {
      final key = '${med.id}|${dose.doseTime.hour}|${dose.doseTime.minute}';
      NotificationService.notifiedDoses.add(key);

      await _cancelNotificationsForDose(med, dose);
      if (!mounted) return;
      await context.read<DoseLogCubit>().logDose(
        medicationId: med.id,
        scheduledTime: dose.scheduledDateTime,
        status: DoseStatus.taken,
      );
      if (!mounted) return;
      await context.read<MedicationCubit>().loadMedications();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('تم تسجيل جرعة ${med.name} بنجاح!'),
          backgroundColor: AppColors.success,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _afterHandled();
    } finally {
      if (mounted) setState(() => _isProcessingAction = false);
    }
  }

  Future<void> _handleSnooze(Medication med, UpcomingDose dose) async {
    if (_isProcessingAction) return;
    setState(() => _isProcessingAction = true);
    try {
      await _cancelNotificationsForDose(med, dose);
      try {
        await _alarmChannel.invokeMethod('snoozeAlarm', {'medication_id': med.id});
      } catch (_) {}

      if (!mounted) return;
      await context.read<DoseLogCubit>().snoozeNotification(
        medicationId: med.id,
        medicationName: med.name,
        originalScheduledTime: dose.scheduledDateTime,
      );
      if (!mounted) return;
      await context.read<MedicationCubit>().loadMedications();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('⏱ تم التأجيل - ستصلك تذكير بعد 10 دقائق'),
          backgroundColor: AppColors.accent,
          behavior: SnackBarBehavior.floating,
        ),
      );
      _afterHandled();
    } finally {
      if (mounted) setState(() => _isProcessingAction = false);
    }
  }

  Future<void> _handleSkip(Medication med, UpcomingDose dose) async {
    if (_isProcessingAction) return;
    setState(() => _isProcessingAction = true);
    try {
      final key = '${med.id}|${dose.doseTime.hour}|${dose.doseTime.minute}';
      NotificationService.notifiedDoses.add(key);

      await _cancelNotificationsForDose(med, dose);
      if (!mounted) return;
      context.read<DoseLogCubit>().logDose(
        medicationId: med.id,
        scheduledTime: dose.scheduledDateTime,
        status: DoseStatus.skipped,
      );
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تم تخطي هذه الجرعة.')),
      );
      _afterHandled();
    } finally {
      if (mounted) setState(() => _isProcessingAction = false);
    }
  }

  void _afterHandled() {
    final remaining = _pendingCount - 1;
    if (remaining <= 0) {
      _stopAlarm();
      NotificationService.silenceAlarm();
      Navigator.pushReplacementNamed(context, '/app_layout');
    } else {
      setState(() => _pendingCount = remaining);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Color(0xFF0F766E),
                Color(0xFF0D5D55),
                Color(0xFF1E293B),
              ],
            ),
          ),
          child: SafeArea(
            child: BlocBuilder<MedicationCubit, MedicationState>(
              buildWhen: (previous, current) =>
                  current is MedicationLoaded || current is MedicationSuccess,
              builder: (context, medState) {
                List<Medication> medications = [];
                if (medState is MedicationLoaded) {
                  medications = medState.medications;
                } else if (medState is MedicationSuccess) {
                  medications = medState.medications;
                }

                final forceMedicationId = ModalRoute.of(context)?.settings.arguments as String?;
                final doses = _getDosesDueNow(medications, forceMedicationId: forceMedicationId);

                if (_pendingCount == 0 && doses.isNotEmpty) {
                  _pendingCount = doses.length;
                }

                if (doses.isEmpty) {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _stopAlarm();
                    NotificationService.silenceAlarm();
                  });
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: EdgeInsets.all(24.w),
                          decoration: BoxDecoration(
                            gradient: AppColors.successGradient,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.success.withValues(alpha: 0.4),
                                blurRadius: 32,
                                offset: const Offset(0, 10),
                              ),
                            ],
                          ),
                          child: Icon(Icons.check_circle_outline_rounded, size: 56.sp, color: Colors.white),
                        ),
                        SizedBox(height: 24.h),
                        Text('لا توجد جرعات مجدولة حالياً',
                          style: TextStyle(fontSize: 20.sp, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        SizedBox(height: 24.h),
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            gradient: const LinearGradient(
                              colors: [Color(0xFF14B8B0), Color(0xFF0F766E)],
                            ),
                          ),
                          child: ElevatedButton(
                            onPressed: () { _stopAlarm(); Navigator.pop(context); },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                            ),
                            child: const Text('عودة'),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final timeStr = _formatTimeArabic(doses.first.scheduledDateTime);

                return Column(
                  children: [
                    SizedBox(height: 16.h),
                    _AlarmHeader(
                      pendingCount: _pendingCount,
                      totalCount: doses.length,
                      timeStr: timeStr,
                    ),
                    SizedBox(height: 16.h),
                    Expanded(
                      child: ListView.separated(
                        padding: EdgeInsets.symmetric(horizontal: 16.w),
                        itemCount: doses.length,
                        separatorBuilder: (_, __) => SizedBox(height: 12.h),
                        itemBuilder: (context, index) {
                          final dose = doses[index];
                          final med = dose.medication;
                          final medColor = _parseHexColor(med.colorHex);
                          final isHandled = !_isProcessingAction && _pendingCount <= index;

                          return _AlarmMedicationCard(
                            medication: med,
                            dose: dose,
                            medColor: medColor,
                            isHandled: isHandled,
                            isProcessingAction: _isProcessingAction,
                            index: index,
                            onTaken: () => _handleTaken(med, dose),
                            onSnooze: () => _handleSnooze(med, dose),
                            onSkip: () => _handleSkip(med, dose),
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  String _formatTimeArabic(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute;
    final displayHour = hour == 0 ? 12 : hour > 12 ? hour - 12 : hour;
    return '${displayHour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';
  }
}

class _AlarmHeader extends StatelessWidget {
  final int pendingCount;
  final int totalCount;
  final String timeStr;

  const _AlarmHeader({
    required this.pendingCount,
    required this.totalCount,
    required this.timeStr,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(height: 8.h),
        _PulsingBellRing(),
        SizedBox(height: 12.h),
        Text(
          timeStr,
          style: TextStyle(
            fontSize: 42.sp,
            fontWeight: FontWeight.bold,
            color: Colors.white,
            letterSpacing: 2,
            shadows: [
              Shadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 20,
                offset: const Offset(0, 4),
              ),
            ],
          ),
        ),
        SizedBox(height: 4.h),
        Text(
          totalCount > 1
              ? 'حان وقت أخذ $totalCount أدوية!'
              : 'حان وقت أخذ الدواء!',
          style: TextStyle(
            fontSize: 16.sp,
            color: Colors.white.withValues(alpha: 0.85),
            fontWeight: FontWeight.w600,
          ),
        ),
        if (totalCount > 1) ...[
          SizedBox(height: 12.h),
          _ProgressDots(count: totalCount, current: totalCount - pendingCount + 1),
        ],
        SizedBox(height: 8.h),
      ],
    );
  }
}

class _PulsingBellRing extends StatefulWidget {
  @override
  State<_PulsingBellRing> createState() => _PulsingBellRingState();
}

class _PulsingBellRingState extends State<_PulsingBellRing>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scale;
  late Animation<double> _opacity;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: true);
    final curved = CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine);
    _scale = Tween<double>(begin: 0.92, end: 1.12).animate(curved);
    _opacity = Tween<double>(begin: 0.5, end: 0.9).animate(curved);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        AnimatedBuilder(
          animation: _opacity,
          builder: (_, child) => Opacity(
            opacity: _opacity.value,
            child: child,
          ),
          child: Container(
            width: 140.w,
            height: 140.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [
                  Color(0xFF14B8B0),
                  Color(0xFF0F766E),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF14B8B0).withValues(alpha: 0.5),
                  blurRadius: 40,
                  spreadRadius: 8,
                ),
              ],
            ),
          ),
        ),
        AnimatedBuilder(
          animation: _scale,
          builder: (_, child) => Transform.scale(scale: _scale.value, child: child),
          child: Container(
            width: 100.w,
            height: 100.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.15),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.3),
                width: 2,
              ),
            ),
            child: Icon(
              Icons.notifications_active_rounded,
              size: 48.sp,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}

class _ProgressDots extends StatelessWidget {
  final int count;
  final int current;

  const _ProgressDots({required this.count, required this.current});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(count, (i) {
        final isActive = i < current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: EdgeInsets.symmetric(horizontal: 4.w),
          width: isActive ? 24.w : 8.w,
          height: 8.h,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4),
            color: isActive ? Colors.white : Colors.white.withValues(alpha: 0.3),
          ),
        );
      }),
    );
  }
}

class _AlarmMedicationCard extends StatelessWidget {
  final Medication medication;
  final UpcomingDose dose;
  final Color medColor;
  final bool isHandled;
  final bool isProcessingAction;
  final int index;
  final VoidCallback onTaken;
  final VoidCallback onSnooze;
  final VoidCallback onSkip;

  const _AlarmMedicationCard({
    required this.medication,
    required this.dose,
    required this.medColor,
    required this.isHandled,
    required this.isProcessingAction,
    required this.index,
    required this.onTaken,
    required this.onSnooze,
    required this.onSkip,
  });

  @override
  Widget build(BuildContext context) {
    return ScaleInTransition(
      show: true,
      beginScale: 0.9,
      duration: Duration(milliseconds: 400 + (index * 80)),
      child: Opacity(
        opacity: isHandled ? 0.4 : 1.0,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              padding: EdgeInsets.all(16.w),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: medColor.withValues(alpha: 0.3),
                  width: 1.5,
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      _MedicationImage(medication: medication, medColor: medColor),
                      SizedBox(width: 12.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              medication.name,
                              style: TextStyle(
                                fontSize: 17.sp,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                            SizedBox(height: 2.h),
                            Text(
                              '${medication.doseAmount} ${_doseUnitLabel(medication.doseUnit)}',
                              style: TextStyle(
                                fontSize: 14.sp,
                                color: Colors.white.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (dose.isSnoozed)
                        Container(
                          padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                          decoration: BoxDecoration(
                            color: AppColors.accent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            'مؤجل',
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: AppColors.accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: 14.h),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: SizedBox(
                          height: 44.h,
                          child: ElevatedButton(
                            onPressed: isProcessingAction ? null : onTaken,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: medColor,
                              foregroundColor: Colors.white,
                              disabledBackgroundColor: medColor.withValues(alpha: 0.5),
                              elevation: 0,
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_circle_outline_rounded, size: 18.sp),
                                SizedBox(width: 4.w),
                                Text(
                                  'أخذت',
                                  style: TextStyle(
                                    fontSize: 14.sp,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      Expanded(
                        flex: 2,
                        child: SizedBox(
                          height: 44.h,
                          child: OutlinedButton(
                            onPressed: isProcessingAction ? null : onSnooze,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: BorderSide(color: Colors.white.withValues(alpha: 0.4)),
                              padding: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.alarm_rounded, size: 16.sp),
                                SizedBox(width: 4.w),
                                Text(
                                  'تأجيل',
                                  style: TextStyle(
                                    fontSize: 13.sp,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      SizedBox(
                        height: 44.h,
                        child: TextButton(
                          onPressed: isProcessingAction ? null : onSkip,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white.withValues(alpha: 0.6),
                            padding: EdgeInsets.symmetric(horizontal: 12.w),
                          ),
                          child: Text(
                            'تخطي',
                            style: TextStyle(
                              fontSize: 13.sp,
                              decoration: TextDecoration.underline,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _doseUnitLabel(DoseUnit unit) {
    switch (unit) {
      case DoseUnit.mg:     return 'مجم';
      case DoseUnit.ml:     return 'مل';
      case DoseUnit.unit:   return 'وحدة';
      case DoseUnit.tablet: return 'حبة';
    }
  }
}

class _MedicationImage extends StatelessWidget {
  final Medication medication;
  final Color medColor;

  const _MedicationImage({required this.medication, required this.medColor});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 52.w,
      height: 52.w,
      decoration: BoxDecoration(
        color: medColor.withValues(alpha: 0.2),
        shape: BoxShape.circle,
        border: Border.all(
          color: medColor.withValues(alpha: 0.4),
          width: 2,
        ),
      ),
      child: medication.imagePath != null &&
              medication.imagePath!.isNotEmpty &&
              File(medication.imagePath!).existsSync()
          ? ClipOval(
              child: Image.file(
                File(medication.imagePath!),
                width: 52.w,
                height: 52.w,
                fit: BoxFit.cover,
              ),
            )
          : Icon(Icons.medication_rounded, size: 26.sp, color: Colors.white),
    );
  }
}
