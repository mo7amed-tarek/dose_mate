import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/di/hive_boxes.dart';
import 'package:dose_mate/core/di/injection_container.dart';
import 'package:dose_mate/core/models/user_settings_model.dart';
import 'package:dose_mate/core/services/notification_service.dart';
import 'package:dose_mate/core/services/fcm_notification_service.dart';
import 'package:dose_mate/core/theme/app_animations.dart';
import 'package:dose_mate/core/widgets/animated_glass_card.dart';
import 'package:dose_mate/features/home/presentation/pages/app_layout.dart';
import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';
import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/domain/entities/medication.dart';
import 'package:dose_mate/features/medication/domain/entities/upcoming_dose.dart';
import 'package:dose_mate/features/medication/presentation/cubit/medication_cubit.dart';
import 'package:dose_mate/features/medication/presentation/cubit/medication_state.dart';
import 'package:dose_mate/features/medication/presentation/cubit/dose_log_cubit.dart';
import 'package:dose_mate/features/medication/presentation/cubit/dose_log_state.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late Box<UserSettingsModel> _settingsBox;
  UserSettingsModel _settings = const UserSettingsModel();
  late AnimationController _greetingController;
  static final _tickStream = Stream.periodic(const Duration(seconds: 30), (_) => DateTime.now()).asBroadcastStream();

  @override
  void initState() {
    super.initState();
    _settingsBox = HiveBoxes.userSettings.get<UserSettingsModel>();
    _settings = _settingsBox.get('settings') ?? const UserSettingsModel();
    _greetingController = AnimationController(
      vsync: this,
      duration: AppAnimations.slow,
    )..forward();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DoseLogCubit>().loadLogsForDate(DateTime.now());
    });
  }

  @override
  void dispose() {
    _greetingController.dispose();
    super.dispose();
  }

  UpcomingDose? _getNextUpcomingDose(List<Medication> medications, Set<String> loggedSet) {
    if (medications.isEmpty) return null;
    final now = DateTime.now();
    final snoozed = context.read<DoseLogCubit>().snoozedDoses;
    List<UpcomingDose> candidates = [];

    for (final med in medications) {
      if (!med.isActive || med.isExpired) continue;
      for (final dt in med.doseTimes) {
        final todayDose = DateTime(now.year, now.month, now.day, dt.hour, dt.minute);
        final doseKey = '${med.id}_${dt.hour}_${dt.minute}';
        final snoozedTime = snoozed[doseKey];

        if (snoozedTime != null && snoozedTime.isAfter(now)) {
          if (snoozedTime.isBefore(med.startDate)) continue;
          candidates.add(UpcomingDose(
            medication: med,
            doseTime: dt,
            scheduledDateTime: snoozedTime,
            isSnoozed: true,
          ));
        } else if (!loggedSet.contains(doseKey)) {
          if (todayDose.isAfter(now)) {
            if (todayDose.isBefore(med.startDate)) continue;
            if (!med.isScheduledOn(todayDose)) continue;
            candidates.add(UpcomingDose(
              medication: med,
              doseTime: dt,
              scheduledDateTime: todayDose,
            ));
          } else {
            final currentIndex = med.doseTimes.indexOf(dt);
            final nextIndex = (currentIndex + 1) % med.doseTimes.length;
            final nextDt = med.doseTimes[nextIndex];
            DateTime nextScheduled = DateTime(now.year, now.month, now.day, nextDt.hour, nextDt.minute);
            if (nextIndex == 0) {
              nextScheduled = nextScheduled.add(const Duration(days: 1));
            }

            if (now.isBefore(nextScheduled)) {
              if (todayDose.isBefore(med.startDate)) continue;
              if (!med.isScheduledOn(todayDose)) continue;
              candidates.add(UpcomingDose(
                medication: med,
                doseTime: dt,
                scheduledDateTime: todayDose,
              ));
            } else {
              // Find next scheduled date
              final tomorrowDose = todayDose.add(const Duration(days: 1));
              DateTime nextScheduledDate = tomorrowDose;
              int searchDays = 0;
              while (searchDays < 60) {
                final checkDate = todayDose.add(Duration(days: searchDays + 1));
                if (med.isScheduledOn(checkDate)) {
                  nextScheduledDate = DateTime(checkDate.year, checkDate.month, checkDate.day, dt.hour, dt.minute);
                  break;
                }
                searchDays++;
              }
              if (nextScheduledDate.isBefore(med.startDate)) continue;
              candidates.add(UpcomingDose(
                medication: med,
                doseTime: dt,
                scheduledDateTime: nextScheduledDate,
              ));
            }
          }
        } else {
          // Find next scheduled date
          DateTime nextScheduledDate = todayDose.add(const Duration(days: 1));
          int searchDays = 0;
          while (searchDays < 60) {
            final checkDate = todayDose.add(Duration(days: searchDays + 1));
            if (med.isScheduledOn(checkDate)) {
              nextScheduledDate = DateTime(checkDate.year, checkDate.month, checkDate.day, dt.hour, dt.minute);
              break;
            }
            searchDays++;
          }
          if (nextScheduledDate.isBefore(med.startDate)) continue;
          candidates.add(UpcomingDose(
            medication: med,
            doseTime: dt,
            scheduledDateTime: nextScheduledDate,
          ));
        }
      }
    }

    if (candidates.isEmpty) return null;
    candidates.sort((a, b) => a.scheduledDateTime.compareTo(b.scheduledDateTime));
    return candidates.first;
  }

  bool _isTakeButtonVisible(UpcomingDose nextDose) {
    final now = DateTime.now();
    final scheduled = nextDose.scheduledDateTime;

    // Allowed to take 30 minutes early
    final allowedStartTime = scheduled.subtract(const Duration(minutes: 30));
    if (now.isBefore(allowedStartTime)) {
      return false;
    }

    if (now.isBefore(scheduled)) {
      return true;
    }

    // If past the scheduled time, can take it until the next dose time
    final med = nextDose.medication;
    if (med.doseTimes.length <= 1) {
      return now.difference(scheduled).inHours < 12;
    }

    final currentIndex = med.doseTimes.indexOf(nextDose.doseTime);
    if (currentIndex != -1) {
      final nextIndex = (currentIndex + 1) % med.doseTimes.length;
      final nextDt = med.doseTimes[nextIndex];
      DateTime nextScheduled = DateTime(scheduled.year, scheduled.month, scheduled.day, nextDt.hour, nextDt.minute);
      if (nextIndex == 0) {
        nextScheduled = nextScheduled.add(const Duration(days: 1));
      }
      if (now.isAfter(nextScheduled) || now.isAtSameMomentAs(nextScheduled)) {
        return false;
      }
    }

    return true;
  }

  String _getCountdownText(DateTime scheduledTime) {
    final difference = scheduledTime.difference(DateTime.now());
    if (difference.isNegative) {
      final lateMinutes = difference.inMinutes.abs();
      if (lateMinutes < 60) {
        if (lateMinutes == 0) return 'الآن';
        return 'متأخر منذ $lateMinutes دقيقة';
      } else {
        final hours = lateMinutes ~/ 60;
        final mins = lateMinutes % 60;
        if (mins == 0) {
          return 'متأخر منذ $hours ساعة';
        }
        return 'متأخر منذ $hours ساعة و $mins دقيقة';
      }
    }
    final totalMinutes = difference.inMinutes;
    if (totalMinutes < 60) {
      return 'بعد $totalMinutes دقيقة';
    } else {
      final hours = totalMinutes ~/ 60;
      final mins = totalMinutes % 60;
      if (mins == 0) {
        return 'بعد $hours ساعة';
      }
      return 'بعد $hours ساعة و $mins دقيقة';
    }
  }

  String _formatTimeDetailed(DateTime dateTime) {
    final hour = dateTime.hour;
    final minute = dateTime.minute;
    final period = hour < 12 ? 'صباحاً' : 'مساءً';
    final displayHour = hour == 0
        ? 12
        : hour > 12
            ? hour - 12
            : hour;
    final hourStr = displayHour.toString().padLeft(2, '0');
    final minuteStr = minute.toString().padLeft(2, '0');
    return '$hourStr:$minuteStr $period';
  }

  Future<void> _refresh() async {
    await context.read<DoseLogCubit>().loadLogsForDate(DateTime.now());
    if (!mounted) return;
    await context.read<MedicationCubit>().loadMedications();
  }

  @override
  Widget build(BuildContext context) {
    final todayStr = DateFormat('EEEE، d MMMM yyyy', 'ar').format(DateTime.now());

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _refresh,
          displacement: 24,
          color: AppColors.primary,
          child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ScaleInTransition(
                show: true,
                beginScale: 0.9,
                duration: const Duration(milliseconds: 500),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'مرحباً، ${FirebaseAuth.instance.currentUser?.displayName ?? _settings.userName}',
                                  style: TextStyle(
                                    fontSize: 22.sp,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              SizedBox(width: 6.w),
                              Icon(Icons.wb_sunny_rounded, color: AppColors.accent, size: 22.sp),
                            ],
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            todayStr,
                            style: TextStyle(
                              fontSize: 13.sp,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _buildIconButton(
                      Icons.emergency_share_rounded,
                      AppColors.error,
                      AppColors.errorLight,
                      'جهات اتصال الطوارئ',
                      () => Navigator.pushNamed(context, '/emergency'),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 16.h),

              ScaleInTransition(
                show: true,
                beginScale: 0.9,
                duration: const Duration(milliseconds: 500),
                child: Text(
                  'الجرعة القادمة',
                  style: TextStyle(
                    fontSize: 20.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),

              SizedBox(height: 12.h),

              BlocBuilder<DoseLogCubit, DoseLogState>(
                buildWhen: (previous, current) => current is DoseLogLoaded,
                builder: (context, logState) {
                  final todayLogs = logState is DoseLogLoaded ? logState.logs : <DoseLogModel>[];
                  final loggedSet = todayLogs
                      .map((l) => '${l.medicationId}_${l.scheduledTime.hour}_${l.scheduledTime.minute}')
                      .toSet();
                  final takenSet = todayLogs
                      .where((l) => l.status == DoseStatus.taken)
                      .map((l) => '${l.medicationId}_${l.scheduledTime.hour}_${l.scheduledTime.minute}')
                      .toSet();
                  final hasTakenAny = takenSet.isNotEmpty;

                  return BlocBuilder<MedicationCubit, MedicationState>(
                    buildWhen: (previous, current) =>
                        current is MedicationLoaded || current is MedicationSuccess,
                    builder: (context, medState) {
                      List<Medication> medications = [];
                      if (medState is MedicationLoaded) {
                        medications = medState.medications;
                      } else if (medState is MedicationSuccess) {
                        medications = medState.medications;
                      }

                      final nextDose = _getNextUpcomingDose(medications, loggedSet);

                      if (nextDose == null) {
                        return FadeSlideTransition(
                          show: true,
                          offsetBegin: const Offset(0, 0.04),
                          child: AnimatedGlassCard(
                            child: Padding(
                              padding: EdgeInsets.all(24.w),
                              child: Center(
                                child: Column(
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(16.w),
                                      decoration: BoxDecoration(
                                        gradient: AppColors.successGradient,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: AppColors.success.withValues(alpha: 0.3),
                                            blurRadius: 20,
                                            offset: const Offset(0, 8),
                                          ),
                                        ],
                                      ),
                                      child: Icon(Icons.check_circle_outline_rounded, size: 36.sp, color: Colors.white),
                                    ),
                                    SizedBox(height: 16.h),
                                    Text(
                                      hasTakenAny ? 'جميع الجرعات تم أخذها اليوم!' : 'لا توجد جرعات قادمة اليوم!',
                                      style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                                    ),
                                    SizedBox(height: 4.h),
                                    Text(
                                      hasTakenAny ? 'أحسنت! استمر في الاهتمام بصحتك.' : 'أضف دواءً جديداً لجدولة التذكيرات.',
                                      style: TextStyle(fontSize: 13.sp, color: AppColors.textSecondary),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }

                      final med = nextDose.medication;
                      final timeStr = _formatTimeDetailed(nextDose.scheduledDateTime);
                      final cardGradient = hasTakenAny ? AppColors.successGradient : AppColors.primaryGradient;
                      final cardShadowColor = hasTakenAny ? AppColors.success : AppColors.primary;

                      return FadeSlideTransition(
                        show: true,
                        offsetBegin: const Offset(0, 0.04),
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(24),
                            gradient: cardGradient,
                            boxShadow: [
                              BoxShadow(
                                color: cardShadowColor.withValues(alpha: 0.35),
                                blurRadius: 24,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: BackdropFilter(
                              filter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                              child: Padding(
                                padding: EdgeInsets.all(20.w),
                                child: Column(
                                  children: [
                                    Row(
                                      crossAxisAlignment: CrossAxisAlignment.center,
                                      children: [
                                        Container(
                                          width: 86.w,
                                          height: 86.w,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: Colors.white,
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black.withValues(alpha: 0.12),
                                                blurRadius: 12,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(50),
                                            child: med.imagePath != null && med.imagePath!.isNotEmpty && File(med.imagePath!).existsSync()
                                                ? Image.file(
                                                    File(med.imagePath!),
                                                    width: 80.w,
                                                    height: 80.w,
                                                    fit: BoxFit.cover,
                                                  )
                                                : Center(
                                                    child: Icon(
                                                      Icons.medication_rounded,
                                                      size: 38.sp,
                                                      color: AppColors.primary,
                                                    ),
                                                  ),
                                          ),
                                        ),
                                        SizedBox(width: 16.w),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                med.name,
                                                style: TextStyle(
                                                  fontSize: 20.sp,
                                                  fontWeight: FontWeight.bold,
                                                  color: Colors.white,
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              SizedBox(height: 4.h),
                                              Text(
                                                med.notes ?? '${med.doseAmount.toInt()} جرعة',
                                                style: TextStyle(
                                                  fontSize: 14.sp,
                                                  color: Colors.white.withValues(alpha: 0.8),
                                                ),
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                              SizedBox(height: 10.h),
                                              Wrap(
                                                spacing: 6.w,
                                                runSpacing: 4.h,
                                                crossAxisAlignment: WrapCrossAlignment.center,
                                                children: [
                                                  Container(
                                                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                                                    decoration: BoxDecoration(
                                                      color: Colors.cyan.withValues(alpha: 0.3),
                                                      borderRadius: BorderRadius.circular(10),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(Icons.schedule_rounded, size: 15.sp, color: Colors.white),
                                                        SizedBox(width: 4.w),
                                                        Text(
                                                          timeStr,
                                                          style: TextStyle(
                                                            fontSize: 14.sp,
                                                            fontWeight: FontWeight.bold,
                                                            color: Colors.white,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                  if (nextDose.isSnoozed)
                                                    Container(
                                                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                                                      decoration: BoxDecoration(
                                                        color: Colors.orange.withValues(alpha: 0.3),
                                                        borderRadius: BorderRadius.circular(10),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Icon(Icons.timer_rounded, size: 15.sp, color: Colors.white),
                                                          SizedBox(width: 4.w),
                                                          Text(
                                                            'تم التأجيل',
                                                            style: TextStyle(
                                                              fontSize: 13.sp,
                                                              fontWeight: FontWeight.bold,
                                                              color: Colors.white,
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  if (hasTakenAny)
                                                    Container(
                                                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                                                      decoration: BoxDecoration(
                                                        color: Colors.green.withValues(alpha: 0.3),
                                                        borderRadius: BorderRadius.circular(10),
                                                      ),
                                                      child: Row(
                                                        mainAxisSize: MainAxisSize.min,
                                                        children: [
                                                          Icon(Icons.check_circle, size: 13.sp, color: Colors.white),
                                                          SizedBox(width: 4.w),
                                                          Text(
                                                            'تم أخذ السابقة',
                                                            style: TextStyle(fontSize: 13.sp, color: Colors.white),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  Container(
                                                    padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 4.h),
                                                    decoration: BoxDecoration(
                                                      color: Colors.purple.withValues(alpha: 0.3),
                                                      borderRadius: BorderRadius.circular(20),
                                                    ),
                                                    child: Row(
                                                      mainAxisSize: MainAxisSize.min,
                                                      children: [
                                                        Icon(Icons.timer_outlined, size: 13.sp, color: Colors.white),
                                                        SizedBox(width: 4.w),
                                                        Flexible(
                                                          child: StreamBuilder<DateTime>(
                                                            stream: _tickStream,
                                                            builder: (context, _) => Text(
                                                              _getCountdownText(nextDose.scheduledDateTime),
                                                              style: TextStyle(
                                                                fontSize: 13.sp,
                                                                color: Colors.white,
                                                                fontWeight: FontWeight.bold,
                                                              ),
                                                              overflow: TextOverflow.ellipsis,
                                                            ),
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),

                                    SizedBox(height: 20.h),
                                    Divider(
                                      color: Colors.white.withValues(alpha: 0.15),
                                      height: 1,
                                    ),
                                    SizedBox(height: 16.h),

                                    if (_isTakeButtonVisible(nextDose))
                                      _buildActionButton(
                                        label: 'تم أخذ الجرعة',
                                        icon: Icons.check_circle_outline,
                                        onTap: () async {
                                          await _cancelDoseNotifications(med, nextDose.scheduledDateTime);
                                          if (!context.mounted) return;
                                          await context.read<DoseLogCubit>().logDose(
                                            medicationId: med.id,
                                            scheduledTime: nextDose.scheduledDateTime,
                                            status: DoseStatus.taken,
                                          );
                                          if (!context.mounted) return;
                                          await context.read<MedicationCubit>().loadMedications();
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            SnackBar(
                                              content: Text('تم تسجيل جرعة ${med.name} بنجاح!'),
                                              backgroundColor: AppColors.success,
                                              behavior: SnackBarBehavior.floating,
                                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                            ),
                                          );
                                        },
                                      )
                                    else
                                      Container(
                                        width: double.infinity,
                                        padding: EdgeInsets.symmetric(vertical: 12.h, horizontal: 16.w),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.15),
                                          borderRadius: BorderRadius.circular(16),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.info_outline, size: 18.sp, color: Colors.white.withValues(alpha: 0.85)),
                                            SizedBox(width: 8.w),
                                            Expanded(
                                              child: Text(
                                                'سيكون تسجيل أخذ الجرعة متاحاً قبل موعدها بـ 30 دقيقة.',
                                                style: TextStyle(
                                                  fontSize: 13.sp,
                                                  fontWeight: FontWeight.w500,
                                                  color: Colors.white.withValues(alpha: 0.9),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),

              if (_settings.isElderlyModeEnabled) ...[
                SizedBox(height: 8.h),
                ScaleInTransition(
                  show: true,
                  beginScale: 0.9,
                  duration: const Duration(milliseconds: 500),
                  child: PulseAnimation(
                    minScale: 0.97,
                    maxScale: 1.03,
                    duration: const Duration(milliseconds: 1500),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: _showSosConfirmation,
                        borderRadius: BorderRadius.circular(20),
                        splashColor: Colors.white.withValues(alpha: 0.2),
                        child: Container(
                          width: double.infinity,
                          padding: EdgeInsets.symmetric(vertical: 18.h),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFDC2626), Color(0xFFEF4444)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(20),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.error.withValues(alpha: 0.4),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.warning_rounded, size: 28.sp, color: Colors.white),
                              SizedBox(width: 10.w),
                              Text(
                                'احتاج إلى مساعدة',
                                style: TextStyle(
                                  fontSize: 18.sp,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                SizedBox(height: 8.h),
              ],

              SizedBox(height: 20.h),

              ScaleInTransition(
                show: true,
                beginScale: 0.9,
                duration: const Duration(milliseconds: 500),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'نظرة سريعة',
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    TextButton(
                      onPressed: () {
                        final appLayoutState = context.findAncestorStateOfType<AppLayoutState>();
                        if (appLayoutState != null) {
                          appLayoutState.setSelectedIndex(2);
                        }
                      },
                      child: Text(
                        'عرض التقارير',
                        style: TextStyle(
                          fontSize: 13.sp,
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: 12.h),

              StaggeredListAnimation(
                itemCount: 1,
                delayPerItem: const Duration(milliseconds: 100),
                itemBuilder: (context, _) =>
                  BlocBuilder<DoseLogCubit, DoseLogState>(
                    buildWhen: (previous, current) => current is DoseLogLoaded,
                    builder: (context, logState) {
                      int missedCount = 0;
                      if (logState is DoseLogLoaded) {
                        missedCount = logState.missedCount;
                      }

                      return Row(
                        children: [
                          Expanded(
                            child: FutureBuilder<int>(
                              future: context.read<DoseLogCubit>().getConsecutiveDays(),
                              builder: (context, snapshot) {
                                final streakDays = snapshot.data ?? 0;
                                return StatCard(value: '$streakDays', label: 'أيام متتالية', color: AppColors.primary, icon: Icons.local_fire_department_rounded);
                              },
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: StatCard(value: '$missedCount', label: 'جرعات فائتة', color: AppColors.error, icon: Icons.close_rounded),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: FutureBuilder<Map<String, double>>(
                              future: context.read<DoseLogCubit>().getWeeklyAdherence(),
                              builder: (context, snapshot) {
                                if (!snapshot.hasData) {
                                  return const Center(child: CircularProgressIndicator());
                                }
                                final weekMap = snapshot.data!;
                                final validValues = weekMap.values.where((v) => v >= 0);
                                double avgCompliance = 1.0;
                                if (validValues.isNotEmpty) {
                                  avgCompliance = validValues.reduce((a, b) => a + b) / validValues.length;
                                }
                                return StatCard(
                                  value: '${(avgCompliance * 100).toInt()}%',
                                  label: 'الالتزام',
                                  color: AppColors.success,
                                  icon: Icons.trending_up_rounded,
                                );
                              },
                            ),
                          ),
                        ],
                      );
                    },
                  ),
              ),

              SizedBox(height: 12.h),
            ],
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildActionButton({
    required String label,
    required IconData icon,
    bool secondary = false,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        splashColor: (secondary ? Colors.white : Colors.white).withValues(alpha: 0.2),
        child: Container(
          padding: EdgeInsets.symmetric(vertical: 16.h),
          decoration: BoxDecoration(
            color: secondary ? Colors.white.withValues(alpha: 0.2) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: secondary ? Border.all(color: Colors.white.withValues(alpha: 0.3), width: 1.5) : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 20.sp,
                color: secondary ? Colors.white : AppColors.primary,
              ),
              SizedBox(width: 6.w),
              Text(
                label,
                style: TextStyle(
                  fontSize: 15.sp,
                  fontWeight: FontWeight.bold,
                  color: secondary ? Colors.white : AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showSosConfirmation() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('احتاج إلى مساعدة'),
        content: const Text('هل أنت متأكد؟\n\nسيتم إرسال إشعار عاجل إلى جهات اتصال الطوارئ المسجلة.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('تأكيد', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await sl<FcmNotificationService>().notifyEmergencyContacts(
        medicationName: 'استغاثة',
        actionType: 'missed',
        time: DateTime.now(),
      );
    } catch (e) {
      debugPrint('SOS: FCM notification error: $e');
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('✅ تم إرسال طلب المساعدة إلى جهات الاتصال'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Future<void> _cancelDoseNotifications(Medication med, DateTime scheduledTime) async {
    if (med.scheduleType == ScheduleType.daily) {
      for (int i = 0; i < med.doseTimes.length; i++) {
        final dt = med.doseTimes[i];
        if (dt.hour == scheduledTime.hour && dt.minute == scheduledTime.minute) {
          await NotificationService.cancelDoseNotifications(med.id, i);
          break;
        }
      }
    } else {
      await NotificationService.cancelAllNotificationsForMedication(med.id);
    }
  }

  Widget _buildIconButton(IconData icon, Color color, Color bgColor, String tooltip, VoidCallback onTap) {
    return Container(
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: IconButton(
        onPressed: onTap,
        icon: Icon(icon),
        color: color,
        tooltip: tooltip,
        iconSize: 20.sp,
      ),
    );
  }}

class CapsuleWidget extends StatelessWidget {
  const CapsuleWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: -0.6,
      child: Container(
        width: 18.w,
        height: 38.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: Colors.black.withValues(alpha: 0.1), width: 0.8),
        ),
        child: Column(
          children: [
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Color(0xFFEF4444),
                  borderRadius: BorderRadius.vertical(top: Radius.circular(8)),
                ),
              ),
            ),
            Expanded(
              child: Container(
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(bottom: Radius.circular(8)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
