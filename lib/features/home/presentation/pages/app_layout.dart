import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/services/notification_service.dart';
import 'package:dose_mate/core/theme/app_animations.dart';
import 'package:dose_mate/features/medication/domain/entities/medication.dart';
import 'package:dose_mate/features/medication/presentation/cubit/medication_cubit.dart';
import 'package:dose_mate/features/medication/presentation/cubit/medication_state.dart';
import 'home_page.dart';
import '../../../medication/presentation/pages/medications_list_page.dart';
import '../../../reports/presentation/pages/reports_page.dart';
import '../../../settings/presentation/pages/settings_page.dart';
import 'package:dose_mate/features/medication/presentation/cubit/dose_log_cubit.dart';
import 'package:dose_mate/features/medication/presentation/cubit/dose_log_state.dart';

class AppLayout extends StatefulWidget {
  const AppLayout({super.key});

  @override
  State<AppLayout> createState() => AppLayoutState();
}

class AppLayoutState extends State<AppLayout> with TickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _fabController;
  late Animation<double> _fabScale;
  Timer? _doseCheckTimer;
  DateTime? _lastBackPress;

  final List<Widget> _pages = [
    const HomePage(),
    const MedicationsListPage(),
    const ReportsPage(),
    const SettingsPage(),
  ];

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      vsync: this,
      duration: AppAnimations.normal,
      value: 1,
    );
    _fabScale = Tween<double>(begin: 0.7, end: 1).animate(
      CurvedAnimation(parent: _fabController, curve: AppAnimations.springBounce),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _performDoseCheck();
    });
    _startDoseChecker();
    _initAlarmService();
  }

  /// starts the background alarm service and listens for native alarm triggers
  void _initAlarmService() {
    if (Platform.isAndroid) {
      NotificationService.startAlarmService();
      const MethodChannel('com.dose_mate/alarm').setMethodCallHandler((call) {
        if (call.method == 'onAlarmTriggered') {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            Navigator.pushNamed(context, '/alarm_reminder');

            _performDoseCheck();
          });
        }
        return Future.value(null);
      });
    }
  }

  void _startDoseChecker() {
    _doseCheckTimer?.cancel();
    _doseCheckTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      _performDoseCheck();
    });
  }

  Future<void> _performDoseCheck() async {
    if (!mounted) return;
    try {
      final state = context.read<MedicationCubit>().state;
      if (state is MedicationLoading) {
        context.read<MedicationCubit>().loadMedications();
        return;
      }
      List<Medication> medications = [];
      if (state is MedicationLoaded) {
        medications = state.medications;
      } else if (state is MedicationSuccess) {
        medications = state.medications;
      } else {
        return;
      }
      final now = DateTime.now();
      DateTime? nextDoseTime;
      bool activeSnoozedDose = false;

      final snoozed = context.read<DoseLogCubit>().snoozedDoses;

      for (final med in medications) {
        if (!med.isActive || med.isExpired) continue;
        if (!med.isScheduledToday) continue;
        for (final dt in med.doseTimes) {
          var doseTime = DateTime(
            now.year,
            now.month,
            now.day,
            dt.hour,
            dt.minute,
          );

          final snoozeKey = '${med.id}_${dt.hour}_${dt.minute}';
          final snoozedTime = snoozed[snoozeKey];
          if (snoozedTime != null) {
            doseTime = snoozedTime;
          }

          final diff = now.difference(doseTime).inSeconds;
          if (diff >= 0 && diff <= 90) {
            final key = '${med.id}|${dt.hour}|${dt.minute}';
            if (snoozedTime != null) {
              activeSnoozedDose = true;
              if (!NotificationService.isAlarmPageVisible) {
                NotificationService.notifiedDoses.add(key);
                debugPrint('DoseChecker: Firing alarm for snoozed ${med.name}');
                Navigator.pushNamed(context, '/alarm_reminder');
                return;
              }
            } else if (!NotificationService.notifiedDoses.contains(key) &&
                !NotificationService.isAlarmPageVisible) {
              NotificationService.notifiedDoses.add(key);
              debugPrint('DoseChecker: Firing alarm reminder page for ${med.name}');
              Navigator.pushNamed(context, '/alarm_reminder');
              return;
            }
          }

          if (doseTime.isAfter(now)) {
            if (nextDoseTime == null || doseTime.isBefore(nextDoseTime)) {
              nextDoseTime = doseTime;
            }
          } else {
            if (snoozedTime == null) {
              final tomorrowDose = doseTime.add(const Duration(days: 1));
              if (nextDoseTime == null || tomorrowDose.isBefore(nextDoseTime)) {
                nextDoseTime = tomorrowDose;
              }
            }
          }
        }
      }


      if (!activeSnoozedDose && Platform.isAndroid) {
        if (nextDoseTime != null) {
          NotificationService.updateNextAlarmTime(nextDoseTime);
        } else {
          NotificationService.updateNextAlarmTime(null);
        }
      }
    } catch (e) {
      debugPrint('DoseChecker error: $e');
    }
  }

  @override
  void dispose() {
    _doseCheckTimer?.cancel();
    _fabController.dispose();
    super.dispose();
  }

  void setSelectedIndex(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  void _onItemTapped(int index) => setSelectedIndex(index);

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<MedicationCubit, MedicationState>(
          listener: (context, state) {
            debugPrint(
              'AppLayout: MedicationCubit state changed -> updating next alarm',
            );
            _performDoseCheck();
          },
        ),
        BlocListener<DoseLogCubit, DoseLogState>(
          listener: (context, state) {
            debugPrint(
              'AppLayout: DoseLogCubit state changed -> updating next alarm',
            );
            _performDoseCheck();
          },
        ),
      ],
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (_selectedIndex != 0) {
            setSelectedIndex(0);
            return;
          }
          final now = DateTime.now();
          if (_lastBackPress != null &&
              now.difference(_lastBackPress!).inSeconds < 2) {
            Navigator.of(context).pop();
            return;
          }
          _lastBackPress = now;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Text('اضغط مرة أخرى للخروج'),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 2),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        },
        child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _selectedIndex,
          children: _pages,
        ),
        floatingActionButton: AnimatedBuilder(
          animation: _fabScale,
          builder: (_, child) =>
              Transform.scale(scale: _fabScale.value, child: child),
          child: Container(
            height: 56.w,
            width: 56.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.4),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: FloatingActionButton(
              onPressed: () => Navigator.pushNamed(context, '/add_medication'),
              elevation: 0,
              highlightElevation: 0,
              backgroundColor: Colors.transparent,
              child: Icon(Icons.add, size: 28.sp, color: Colors.white),
            ),
          ),
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        bottomNavigationBar: Container(
          margin: EdgeInsets.only(left: 16.w, right: 16.w, bottom: 16.h),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 32,
                offset: const Offset(0, 12),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: Container(
                height: 64.h,
                decoration: BoxDecoration(
                  color: AppColors.glassBackground,
                  border: Border.all(color: AppColors.glassBorder),
                ),
                child: Row(
                  children: <Widget>[
                    _buildNavItem(0, Icons.home_rounded, 'الرئيسية'),
                    _buildNavItem(1, Icons.medication_rounded, 'الأدوية'),
                    const Spacer(),
                    _buildNavItem(2, Icons.analytics_rounded, 'التقارير'),
                    _buildNavItem(3, Icons.person_rounded, 'الحساب'),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final isSelected = _selectedIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => _onItemTapped(index),
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: AppAnimations.fast,
          padding: EdgeInsets.symmetric(vertical: 6.h),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.primary.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              AnimatedContainer(
                duration: AppAnimations.fast,
                width: isSelected ? 32.w : 24.w,
                height: isSelected ? 32.w : 24.w,
                decoration: BoxDecoration(
                  color: isSelected ? AppColors.primary : Colors.transparent,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: isSelected ? Colors.white : AppColors.textLight,
                  size: 18.sp,
                ),
              ),
              SizedBox(height: 2.h),
              AnimatedDefaultTextStyle(
                duration: AppAnimations.fast,
                style: TextStyle(
                  color: isSelected ? AppColors.primary : AppColors.textLight,
                  fontSize: 10.sp,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  height: 1.2,
                ),
                child: Text(label),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
