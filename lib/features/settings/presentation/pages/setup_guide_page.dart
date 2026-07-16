import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/services/notification_service.dart';

class SetupGuidePage extends StatelessWidget {
  const SetupGuidePage({super.key});

  static const _channel = MethodChannel('com.dose_mate/alarm');

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: const Text('إعدادات المنبه'),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(20.w),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // بانر علوي (مشترك Android و iOS)
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  gradient: AppColors.primaryGradient,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.3),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Icon(Icons.notifications_active_rounded, size: 48.sp, color: Colors.white),
                    SizedBox(height: 12.h),
                    Text(
                      'تأكد من وصول المنبه في الوقت المحدد',
                      style: TextStyle(
                        fontSize: 18.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      Platform.isIOS
                          ? 'على iPhone نحتاج إذن الإشعارات وتحديث الخلفية عشان يوصلك المنبه حتى لو مقفول التطبيق'
                          : 'الأجهزة الحديثة تحتاج إعدادات إضافية عشان المنبه يشتغل حتى لو التطبيق مقفول',
                      style: TextStyle(fontSize: 13.sp, color: Colors.white70),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24.h),

              // خطوات Android
              if (Platform.isAndroid) ...[
                _buildStepCard(
                  stepNumber: '1',
                  title: 'تعطيل تحسين البطارية',
                  description: 'السماح للتطبيق بالعمل في الخلفية بدون قيود',
                  icon: Icons.battery_full_rounded,
                  iconColor: AppColors.success,
                  buttonText: 'فتح الإعدادات',
                  onTap: () async {
                    await _channel.invokeMethod('openBatterySettings');
                    await NotificationService.refreshExactAlarmPermission();
                  },
                ),
                SizedBox(height: 16.h),
                _buildStepCard(
                  stepNumber: '2',
                  title: 'تفعيل التشغيل التلقائي (Autostart)',
                  description: 'السماح للتطبيق بالبدء تلقائياً عند تشغيل الجهاز',
                  icon: Icons.power_settings_new_rounded,
                  iconColor: AppColors.accent,
                  buttonText: 'فتح الإعدادات',
                  onTap: () async {
                    await _channel.invokeMethod('openAutostartSettings');
                    await NotificationService.refreshExactAlarmPermission();
                  },
                ),
                SizedBox(height: 16.h),
                _buildStepCard(
                  stepNumber: '3',
                  title: 'الموافقة على صلاحية المنبه بالضبط',
                  description: 'السماح للتطبيق باستخدام المنبه بدقة في الوقت المحدد',
                  icon: Icons.alarm_rounded,
                  iconColor: AppColors.primary,
                  buttonText: 'طلب الصلاحية',
                  onTap: () async {
                    await _channel.invokeMethod('requestExactAlarm');
                    await NotificationService.refreshExactAlarmPermission();
                  },
                ),
                SizedBox(height: 16.h),
                _buildStepCard(
                  stepNumber: '4',
                  title: 'صلاحية الظهور فوق التطبيقات الأخرى',
                  description: 'مطلوبة لفتح شاشة المنبه فوراً وتنبيهك حتى لو كنت تستخدم تطبيقاً آخر',
                  icon: Icons.picture_in_picture_rounded,
                  iconColor: Colors.purple,
                  buttonText: 'تفعيل الصلاحية',
                  onTap: () async {
                    await _channel.invokeMethod('requestOverlayPermission');
                  },
                ),
              ],

              // خطوات iOS
              if (Platform.isIOS) ...[
                _buildStepCard(
                  stepNumber: '1',
                  title: 'السماح بالإشعارات',
                  description: 'افتح الإعدادات وتأكد أن إشعارات DoseMate مفعّلة (صوت + بانر)',
                  icon: Icons.notifications_active_rounded,
                  iconColor: AppColors.primary,
                  buttonText: 'إعدادات التطبيق',
                  onTap: () async {
                    await _channel.invokeMethod('openBatterySettings'); // يفتح iOS Settings
                  },
                ),
                SizedBox(height: 16.h),
                _buildStepCard(
                  stepNumber: '2',
                  title: 'تفعيل تحديث الخلفية',
                  description: 'Settings ← General ← Background App Refresh ← DoseMate ← تفعيل',
                  icon: Icons.refresh_rounded,
                  iconColor: AppColors.accent,
                  buttonText: 'إعدادات الجهاز',
                  onTap: () async {
                    await _channel.invokeMethod('openAutostartSettings'); // يفتح iOS Settings
                  },
                ),
                SizedBox(height: 16.h),
                _buildStepCard(
                  stepNumber: '3',
                  title: 'اختبار المنبه',
                  description: 'تأكد وصول إشعار تجريبي من DoseMate',
                  icon: Icons.alarm_rounded,
                  iconColor: AppColors.success,
                  buttonText: 'إرسال اختبار',
                  onTap: () async {
                    await NotificationService.sendTestNotification();
                  },
                ),
              ],

              SizedBox(height: 24.h),

              // ملاحظة ختامية
              Container(
                padding: EdgeInsets.all(16.w),
                decoration: BoxDecoration(
                  color: AppColors.accentLight,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline_rounded, color: AppColors.accent, size: 20.sp),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: Text(
                        Platform.isIOS
                            ? 'على iPhone: تأكد أن وضع عدم الإزعاج (Do Not Disturb) مش مفعّل وقت مواعيد الدواء. '
                            'المنبه هيشتغل حتى لو مقفول التطبيق.'
                            : 'بعد تفعيل الإعدادات، تأكد من إبقاء التطبيق في الخلفية ولا تقفله من الـ Recents. '
                            'المنبه هيشتغل حتى لو مقفول.',
                        style: TextStyle(fontSize: 13.sp, color: AppColors.textPrimary, height: 1.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStepCard({
    required String stepNumber,
    required String title,
    required String description,
    required IconData icon,
    required Color iconColor,
    required String buttonText,
    required VoidCallback onTap,
  }) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44.w,
            height: 44.w,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                stepNumber,
                style: TextStyle(
                  fontSize: 18.sp,
                  fontWeight: FontWeight.bold,
                  color: iconColor,
                ),
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  description,
                  style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
          Material(
            color: iconColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                child: Text(
                  buttonText,
                  style: TextStyle(
                    fontSize: 12.sp,
                    fontWeight: FontWeight.bold,
                    color: iconColor,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
