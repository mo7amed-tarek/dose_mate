import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/di/hive_boxes.dart';
import 'package:dose_mate/core/models/user_settings_model.dart';
import 'package:dose_mate/core/widgets/animated_glass_card.dart';
import 'package:dose_mate/features/emergency/presentation/cubit/emergency_contact_cubit.dart';
import 'package:dose_mate/features/emergency/presentation/cubit/emergency_contact_state.dart';

class ElderlyModePage extends StatefulWidget {
  const ElderlyModePage({super.key});

  @override
  State<ElderlyModePage> createState() => _ElderlyModePageState();
}

class _ElderlyModePageState extends State<ElderlyModePage> {
  late Box<UserSettingsModel> _settingsBox;
  UserSettingsModel _settings = const UserSettingsModel();

  @override
  void initState() {
    super.initState();
    _settingsBox = HiveBoxes.userSettings.get<UserSettingsModel>();
    _settings = _settingsBox.get('settings') ?? const UserSettingsModel();
    context.read<EmergencyContactCubit>().loadContacts();
  }

  void _updateSettings(UserSettingsModel newSettings) {
    _settingsBox.put('settings', newSettings);
    setState(() => _settings = newSettings);
  }

  void _showAddContactDialog() {
    final nameController = TextEditingController();
    final phoneController = TextEditingController();
    final relationController = TextEditingController();
    final emailController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
        ),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 40.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: AppColors.border,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                SizedBox(height: 20.h),
                Text(
                  'إضافة جهة اتصال جديدة',
                  style: TextStyle(
                    fontSize: 18.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 20.h),
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'الاسم',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: phoneController,
                  decoration: const InputDecoration(
                    labelText: 'رقم الهاتف',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                  keyboardType: TextInputType.phone,
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: relationController,
                  decoration: const InputDecoration(
                    labelText: 'صلة القرابة',
                    prefixIcon: Icon(Icons.people_outline),
                  ),
                ),
                SizedBox(height: 12.h),
                TextField(
                  controller: emailController,
                  decoration: const InputDecoration(
                    labelText: 'البريد الإلكتروني (اختياري)',
                    hintText: 'لاستقبال إشعارات التطبيق',
                    prefixIcon: Icon(Icons.email_outlined),
                  ),
                  keyboardType: TextInputType.emailAddress,
                ),
                SizedBox(height: 24.h),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(ctx),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(color: AppColors.border),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: EdgeInsets.symmetric(vertical: 14.h),
                        ),
                        child: const Text('إلغاء', style: TextStyle(color: AppColors.textSecondary)),
                      ),
                    ),
                    SizedBox(width: 12.w),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          if (nameController.text.trim().isEmpty || phoneController.text.trim().isEmpty) return;
                          context.read<EmergencyContactCubit>().addContact(EmergencyContact(
                            name: nameController.text.trim(),
                            phone: phoneController.text.trim(),
                            relation: relationController.text.trim(),
                            isEnabled: true,
                            email: emailController.text.trim().isEmpty ? null : emailController.text.trim().toLowerCase(),
                          ));
                          Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: EdgeInsets.symmetric(vertical: 14.h),
                        ),
                        child: const Text('إضافة', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContactAvatar(EmergencyContact contact) {
    IconData iconData = Icons.person;
    Color bgColor = const Color(0xFFF1F5F9);
    Color iconColor = AppColors.textSecondary;

    final relation = contact.relation.toLowerCase();
    if (relation.contains('طبيب') || relation.contains('دكتور')) {
      iconData = Icons.local_hospital_rounded;
      bgColor = const Color(0xFFFEE2E2);
      iconColor = AppColors.error;
    } else if (relation.contains('ابن') || relation.contains('بنت')) {
      iconData = Icons.family_restroom_rounded;
      bgColor = const Color(0xFFE0F2FE);
      iconColor = const Color(0xFF0369A1);
    }

    return CircleAvatar(
      backgroundColor: bgColor,
      child: Icon(iconData, color: iconColor, size: 20.sp),
    );
  }



  @override
  Widget build(BuildContext context) {
    final isEnabled = _settings.isElderlyModeEnabled;

    return Scaffold(
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: const Text('وضع كبار السن')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AnimatedGlassCard(
                padding: EdgeInsets.all(20.w),
                borderRadius: 20,
                gradient: const LinearGradient(
                  colors: [AppColors.primaryLight, Colors.white],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderColor: AppColors.primary.withValues(alpha: 0.2),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28.w,
                      backgroundColor: Colors.white,
                      child: Icon(Icons.support_agent_rounded, color: AppColors.primary, size: 28.sp),
                    ),
                    SizedBox(width: 16.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'تفعيل وضع كبار السن',
                            style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: AppColors.primaryDark),
                          ),
                          SizedBox(height: 4.h),
                          Text(
                            'إرسال تنبيهات تلقائية للأقارب في حال نسيان الدواء',
                            style: TextStyle(fontSize: 12.sp, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Switch(
                      value: isEnabled,
                      onChanged: (val) => _updateSettings(_settings.copyWith(isElderlyModeEnabled: val)),
                      activeThumbColor: AppColors.primary,
                      activeTrackColor: AppColors.primaryLight,
                    ),
                  ],
                ),
              ),

              SizedBox(height: 24.h),

              Text(
                'جهات الاتصال المفعلة',
                style: TextStyle(fontSize: 16.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
              ),
              SizedBox(height: 12.h),

              BlocBuilder<EmergencyContactCubit, EmergencyContactState>(
                builder: (context, state) {
                  if (state is EmergencyContactLoading) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (state is EmergencyContactLoaded) {
                    if (state.contacts.isEmpty) {
                      return Padding(
                        padding: EdgeInsets.symmetric(vertical: 24.h),
                        child: Text(
                          'لا توجد جهات اتصال. أضف جهة اتصال لتفعيل التنبيهات.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary),
                        ),
                      );
                    }
                    return ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: state.contacts.length,
                      itemBuilder: (context, index) {
                        final contact = state.contacts[index];
                        return Dismissible(
                          key: Key('${contact.name}_${contact.phone}'),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerLeft,
                            padding: EdgeInsets.only(left: 20.w),
                            margin: EdgeInsets.only(bottom: 8.h),
                            decoration: BoxDecoration(color: AppColors.error, borderRadius: BorderRadius.circular(12)),
                            child: Icon(Icons.delete_forever, color: Colors.white, size: 28.sp),
                          ),
                          confirmDismiss: (dir) async {
                            return await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: const Text('حذف جهة الاتصال'),
                                content: Text('هل أنت متأكد من حذف ${contact.name}؟'),
                                actions: [
                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                                  TextButton(
                                    onPressed: () => Navigator.pop(ctx, true),
                                    child: const Text('حذف', style: TextStyle(color: AppColors.error)),
                                  ),
                                ],
                              ),
                            );
                          },
                          onDismissed: (_) {
                            context.read<EmergencyContactCubit>().deleteContact(contact);
                          },
                          child: AnimatedGlassCard(
                            margin: EdgeInsets.only(bottom: 8.h),
                            padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                            borderRadius: 14,
                            child: Row(
                              children: [
                                _buildContactAvatar(contact),
                                SizedBox(width: 12.w),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        contact.name,
                                        style: TextStyle(
                                          fontSize: 15.sp,
                                          fontWeight: FontWeight.bold,
                                          color: isEnabled ? AppColors.textPrimary : AppColors.textLight,
                                        ),
                                      ),
                                      SizedBox(height: 2.h),
                                      Text(
                                        '${contact.phone} • ${contact.relation}',
                                        style: TextStyle(
                                          fontSize: 13.sp,
                                          color: isEnabled ? AppColors.textSecondary : AppColors.textLight,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Switch(
                                  value: contact.isEnabled && isEnabled,
                                  onChanged: isEnabled
                                      ? (val) => context.read<EmergencyContactCubit>().toggleContactEnabled(contact, val)
                                      : null,
                                  activeThumbColor: AppColors.primary,
                                  activeTrackColor: AppColors.primaryLight,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  }
                  return const SizedBox();
                },
              ),

              SizedBox(height: 24.h),
              OutlinedButton.icon(
                onPressed: isEnabled ? _showAddContactDialog : null,
                icon: const Icon(Icons.add),
                label: const Text('إضافة جهة اتصال جديدة'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
