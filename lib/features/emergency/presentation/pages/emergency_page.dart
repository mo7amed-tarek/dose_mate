import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/models/user_settings_model.dart';
import 'package:dose_mate/core/widgets/animated_glass_card.dart';
import 'package:dose_mate/features/emergency/presentation/cubit/emergency_contact_cubit.dart';
import 'package:dose_mate/features/emergency/presentation/cubit/emergency_contact_state.dart';

class EmergencyPage extends StatefulWidget {
  const EmergencyPage({super.key});

  @override
  State<EmergencyPage> createState() => _EmergencyPageState();
}

class _EmergencyPageState extends State<EmergencyPage> {
  @override
  void initState() {
    super.initState();
    context.read<EmergencyContactCubit>().loadContacts();
  }

  Future<void> _makePhoneCall(String phoneNumber) async {
    final launchUri = Uri(scheme: 'tel', path: phoneNumber);
    if (await canLaunchUrl(launchUri)) {
      await launchUrl(launchUri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('لا يمكن إجراء المكالمة')));
    }
  }

  void _showContactDialog([EmergencyContact? contact]) {
    final nameController = TextEditingController(text: contact?.name ?? '');
    final phoneController = TextEditingController(text: contact?.phone ?? '');
    final relationController = TextEditingController(text: contact?.relation ?? '');
    final emailController = TextEditingController(text: contact?.email ?? '');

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
                  contact == null ? 'إضافة جهة اتصال' : 'تعديل جهة اتصال',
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
                    labelText: 'البريد الإلكتروني',
                    hintText: 'الإيميل المسجّل على التطبيق',
                    helperText: 'مطلوب لإرسال إشعارات الجرعات الفائتة',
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
                          if (nameController.text.isEmpty || phoneController.text.isEmpty) return;
                          final newContact = EmergencyContact(
                            name: nameController.text.trim(),
                            phone: phoneController.text.trim(),
                            relation: relationController.text.trim(),
                            isEnabled: contact?.isEnabled ?? true,
                            email: emailController.text.trim().isEmpty ? null : emailController.text.trim().toLowerCase(),
                          );
                          final cubit = context.read<EmergencyContactCubit>();
                          contact == null ? cubit.addContact(newContact) : cubit.replaceContact(contact, newContact);
                          Navigator.pop(ctx);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          padding: EdgeInsets.symmetric(vertical: 14.h),
                        ),
                        child: const Text('حفظ', style: TextStyle(color: Colors.white)),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      resizeToAvoidBottomInset: false,
      appBar: AppBar(title: const Text('جهات اتصال الطوارئ')),
      body: BlocBuilder<EmergencyContactCubit, EmergencyContactState>(
        builder: (context, state) {
          if (state is EmergencyContactLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is EmergencyContactLoaded) {
            final contacts = state.contacts;
            if (contacts.isEmpty) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: EdgeInsets.all(20.w),
                      decoration: const BoxDecoration(color: AppColors.errorLight, shape: BoxShape.circle),
                      child: Icon(Icons.contact_phone_outlined, size: 48.sp, color: AppColors.error),
                    ),
                    SizedBox(height: 16.h),
                    Text('لا توجد جهات اتصال للطوارئ', style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                    SizedBox(height: 8.h),
                    Text('أضف طبيبك أو أحد أفراد عائلتك', style: TextStyle(fontSize: 14.sp, color: AppColors.textSecondary)),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: EdgeInsets.all(20.w),
              itemCount: contacts.length,
              itemBuilder: (context, index) {
                final contact = contacts[index];
                return Dismissible(
                  key: Key('${contact.name}_${contact.phone}'),
                  direction: DismissDirection.endToStart,
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    margin: EdgeInsets.only(bottom: 10.h),
                    decoration: BoxDecoration(gradient: AppColors.errorGradient, borderRadius: BorderRadius.circular(16)),
                    child: Icon(Icons.delete_rounded, color: Colors.white, size: 28.sp),
                  ),
                  confirmDismiss: (dir) async {
                    return await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('تأكيد الحذف'),
                        content: Text('هل تريد حذف ${contact.name}؟'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('إلغاء')),
                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('حذف', style: TextStyle(color: AppColors.error))),
                        ],
                      ),
                    );
                  },
                  onDismissed: (_) => context.read<EmergencyContactCubit>().deleteContact(contact),
                  child: AnimatedGlassCard(
                    margin: EdgeInsets.only(bottom: 10.h),
                    padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
                    borderRadius: 18,
                    child: Row(
                      children: [
                        Container(
                          padding: EdgeInsets.all(8.w),
                          decoration: BoxDecoration(color: AppColors.errorLight, borderRadius: BorderRadius.circular(10)),
                          child: Icon(Icons.person, color: AppColors.error, size: 22.sp),
                        ),
                        SizedBox(width: 12.w),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(contact.name, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15.sp, color: AppColors.textPrimary)),
                              SizedBox(height: 2.h),
                              Text('${contact.relation} • ${contact.phone}', style: TextStyle(color: AppColors.textSecondary, fontSize: 13.sp)),
                              if (contact.email != null && contact.email!.isNotEmpty) ...[
                                SizedBox(height: 2.h),
                                Row(
                                  children: [
                                    Icon(Icons.email_outlined, size: 12.sp, color: AppColors.primary),
                                    SizedBox(width: 4.w),
                                    Flexible(
                                      child: Text(contact.email!, style: TextStyle(color: AppColors.primary, fontSize: 11.sp)),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            InkWell(
                              onTap: () => _showContactDialog(contact),
                              borderRadius: BorderRadius.circular(8),
                              child: Padding(
                                padding: EdgeInsets.all(6.w),
                                child: Icon(Icons.edit_outlined, color: AppColors.textLight, size: 18.sp),
                              ),
                            ),
                            SizedBox(width: 4.w),
                            InkWell(
                              onTap: () => _makePhoneCall(contact.phone),
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                padding: EdgeInsets.all(6.w),
                                decoration: BoxDecoration(color: AppColors.successLight, borderRadius: BorderRadius.circular(8)),
                                child: Icon(Icons.call_rounded, color: AppColors.success, size: 18.sp),
                              ),
                            ),
                          ],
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
      floatingActionButton: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: AppColors.primaryGradient,
          boxShadow: [
            BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4)),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () => _showContactDialog(),
          backgroundColor: Colors.transparent,
          elevation: 0,
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('إضافة جهة اتصال', style: TextStyle(color: Colors.white)),
        ),
      ),
    );
  }
}
