import 'package:dose_mate/core/di/hive_boxes.dart';
import 'package:dose_mate/core/di/injection_container.dart';
import 'package:dose_mate/core/services/notification_service.dart';
import 'package:dose_mate/core/services/data_reset_service.dart';
import 'package:dose_mate/core/services/firestore_sync_service.dart';
import 'package:dose_mate/core/theme/app_animations.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/models/user_settings_model.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late Box<UserSettingsModel> _settingsBox;
  UserSettingsModel _settings = const UserSettingsModel();

  @override
  void initState() {
    super.initState();
    _settingsBox = HiveBoxes.userSettings.get<UserSettingsModel>();
    _settings = _settingsBox.get('settings') ?? const UserSettingsModel();
  }

  void _saveSettings(UserSettingsModel newSettings) {
    _settingsBox.put('settings', newSettings);
    setState(() => _settings = newSettings);
    sl<FirestoreSyncService>().syncUserSettings(newSettings);
  }

  void _showEditProfileDialog() {
    final nameController = TextEditingController(text: _settings.userName);
    final emailController = TextEditingController(text: _settings.email ?? '');

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('تعديل الملف الشخصي'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: 'الاسم')),
            SizedBox(height: 12.h),
            TextField(controller: emailController, decoration: const InputDecoration(labelText: 'البريد الإلكتروني'), keyboardType: TextInputType.emailAddress),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              if (nameController.text.trim().isEmpty) return;
              _saveSettings(_settings.copyWith(
                userName: nameController.text.trim(),
                email: emailController.text.trim().isEmpty ? null : emailController.text.trim(),
              ));
              Navigator.pop(ctx);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _showInfoDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('حسناً')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final firebaseUser = FirebaseAuth.instance.currentUser;
    final userName = firebaseUser?.displayName ?? _settings.userName;
    final userEmail = firebaseUser?.email ?? _settings.email ?? 'لا يوجد بريد مسجل';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ListView(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          children: [
            // User Profile Card
            ScaleInTransition(
              show: true,
              beginScale: 0.92,
              duration: const Duration(milliseconds: 500),
              child: Container(
                padding: EdgeInsets.all(20.w),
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
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28.w,
                      backgroundColor: Colors.white.withValues(alpha: 0.2),
                      child: Text(
                        userName.isNotEmpty ? userName[0].toUpperCase() : 'أ',
                        style: TextStyle(fontSize: 22.sp, color: Colors.white, fontWeight: FontWeight.bold),
                      ),
                    ),
                    SizedBox(width: 14.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(userName, style: TextStyle(fontSize: 17.sp, fontWeight: FontWeight.bold, color: Colors.white)),
                          SizedBox(height: 2.h),
                          Text(userEmail, style: TextStyle(fontSize: 12.sp, color: Colors.white.withValues(alpha: 0.8))),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _showEditProfileDialog,
                      icon: Icon(Icons.edit_rounded, color: Colors.white.withValues(alpha: 0.8), size: 20.sp),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 24.h),

            _buildSectionTitle('الملف الشخصي والتنبيهات'),
            _buildSettingTile(Icons.person_outline_rounded, 'الملف الشخصي', onTap: _showEditProfileDialog),
            _buildSettingTile(
              Icons.notifications_active_outlined,
              'التذكيرات والمنبهات',
              subtitle: _settings.notificationsEnabled ? 'مفعّلة' : 'معطّلة',
              trailing: Switch(
                value: _settings.notificationsEnabled,
                onChanged: (val) async {
                  _saveSettings(_settings.copyWith(notificationsEnabled: val));
                  if (val) {
                    await NotificationService.rescheduleAllMedications();
                  } else {
                    await NotificationService.cancelAllNotifications();
                  }
                },
              ),
            ),
            _buildSettingTile(
              Icons.support_agent_rounded,
              'وضع كبار السن',
              subtitle: _settings.isElderlyModeEnabled ? 'مفعّل' : 'معطّل',
              onTap: () async {
                await Navigator.pushNamed(context, '/elderly_mode');
                setState(() => _settings = _settingsBox.get('settings') ?? const UserSettingsModel());
              },
            ),
            _buildSettingTile(Icons.monitor_heart_outlined, 'المؤشرات الحيوية', subtitle: 'ضغط، سكر، نبض، وزن', onTap: () => Navigator.pushNamed(context, '/vitals')),
            _buildSettingTile(Icons.emergency_share_rounded, 'جهات اتصال الطوارئ', onTap: () => Navigator.pushNamed(context, '/emergency')),

            SizedBox(height: 16.h),

            _buildSectionTitle('التطبيق والمزامنة'),
            _buildSettingTile(
              Icons.language_rounded,
              'اللغة',
              trailingText: 'العربية',
              onTap: () => _showInfoDialog('اللغة', 'التطبيق يدعم العربية حالياً. سيتم إضافة لغات أخرى في التحديثات القادمة.'),
            ),
            _buildSettingTile(
              Icons.cloud_done_outlined,
              'النسخ الاحتياطي والمزامنة',
              subtitle: FirebaseAuth.instance.currentUser != null ? 'مزامنة سحابية مفعّلة ✓' : 'غير مسجّل الدخول',
              onTap: () => _showInfoDialog(
                'النسخ الاحتياطي والمزامنة',
                FirebaseAuth.instance.currentUser != null
                    ? 'بياناتك (الأدوية، الجرعات، المؤشرات الحيوية، والإعدادات) محفوظة على السحابة تلقائياً.\n\nيمكنك فتح حسابك على أي جهاز واسترجاع كل بياناتك.'
                    : 'سجّل دخولك لتفعيل المزامنة السحابية واسترجاع بياناتك على أي جهاز.',
              ),
            ),

            SizedBox(height: 16.h),

            _buildSectionTitle('المساعدة والمعلومات'),
            _buildSettingTile(Icons.help_outline_rounded, 'المساعدة والدعم', onTap: () => _showInfoDialog('المساعدة والدعم', '• أضف أدويتك من الزر (+) في الشاشة الرئيسية\n• ستصلك تنبيهات في مواعيد الجرعات\n• راجع التقارير لمتابعة التزامك\n• فعّل وضع كبار السن لتنبيه الأقارب')),
            _buildSettingTile(Icons.privacy_tip_outlined, 'سياسة الخصوصية', onTap: () => Navigator.pushNamed(context, '/privacy_policy')),
            _buildSettingTile(Icons.info_outline_rounded, 'عن تطبيق DoseMate', trailingText: 'v1.0.0', onTap: () => _showInfoDialog('عن DoseMate', 'DoseMate v1.0.0\n\nتطبيق عربي لإدارة الأدوية وتذكير الجرعات ومتابعة الالتزام بالعلاج.')),

            SizedBox(height: 24.h),

            // Logout Button
            ScaleInTransition(
              show: true,
              beginScale: 0.95,
              duration: const Duration(milliseconds: 500),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.errorLight,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.error.withValues(alpha: 0.2)),
                ),
                child: Material(
                  color: Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  child: InkWell(
                    onTap: () {
                      showDialog(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('تسجيل الخروج'),
                          content: const Text('هل أنت متأكد من تسجيل الخروج؟'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
                            TextButton(
                              onPressed: () async {
                                Navigator.pop(ctx);
                                await DataResetService.clearAllUserData();
                                await FirebaseAuth.instance.signOut();
                                if (context.mounted) {
                                  Navigator.pushReplacementNamed(context, '/login');
                                }
                              },
                              child: const Text('تأكيد', style: TextStyle(color: AppColors.error)),
                            ),
                          ],
                        ),
                      );
                    },
                    borderRadius: BorderRadius.circular(14),
                    splashColor: AppColors.error.withValues(alpha: 0.12),
                    highlightColor: AppColors.error.withValues(alpha: 0.06),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                      child: Row(
                        children: [
                          const Icon(Icons.logout_rounded, color: AppColors.error),
                          SizedBox(width: 12.w),
                          Text('تسجيل الخروج', style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: AppColors.error)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(height: 12.h),
            ScaleInTransition(
              show: true,
              beginScale: 0.95,
              duration: const Duration(milliseconds: 600),
              child: Center(
                child: Text('الإصدار 1.0.0', style: TextStyle(fontSize: 12.sp, color: AppColors.textLight)),
              ),
            ),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: EdgeInsets.only(right: 4.w, bottom: 8.h, top: 4.h),
      child: Text(
        title,
        style: TextStyle(fontSize: 13.sp, fontWeight: FontWeight.w700, color: AppColors.primary),
      ),
    );
  }

  Widget _buildSettingTile(IconData icon, String title, {String? subtitle, String? trailingText, Widget? trailing, VoidCallback? onTap}) {
    return Container(
      margin: EdgeInsets.only(bottom: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.02), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          splashColor: AppColors.primary.withValues(alpha: 0.08),
          highlightColor: AppColors.primary.withValues(alpha: 0.04),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            child: Row(
              children: [
                Container(
                  padding: EdgeInsets.all(8.w),
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 20.sp),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontSize: 14.sp, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                      if (subtitle != null) ...[
                        SizedBox(height: 2.h),
                        Text(subtitle, style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary)),
                      ],
                    ],
                  ),
                ),
                trailing ??
                    (trailingText != null
                        ? Text(trailingText, style: TextStyle(fontSize: 13.sp, color: AppColors.textSecondary))
                        : Icon(Icons.chevron_left_rounded, size: 22.sp, color: AppColors.textLight)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
