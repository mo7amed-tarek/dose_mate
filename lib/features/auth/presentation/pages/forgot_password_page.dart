import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_animations.dart';
import '../../../../core/widgets/animated_glass_card.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({super.key});

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      context.read<AuthCubit>().sendPasswordReset(email: _emailController.text.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.surfaceGradient),
        child: BlocConsumer<AuthCubit, AuthState>(
          listener: (context, state) {
            if (state is PasswordResetSent) {
              showDialog(
                context: context,
                barrierDismissible: false,
                builder: (context) => AlertDialog(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  title: Text('تم إرسال الرابط', textAlign: TextAlign.center, style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                  content: Text('لقد أرسلنا رابط إعادة تعيين كلمة المرور إلى بريدك الإلكتروني. يرجى التحقق من صندوق الوارد أو البريد العشوائي (Spam).', textAlign: TextAlign.center, style: GoogleFonts.cairo()),
                  actions: [
                    TextButton(
                      onPressed: () { Navigator.pop(context); Navigator.pop(context); },
                      child: Text('حسناً', style: GoogleFonts.cairo(color: AppColors.primary, fontWeight: FontWeight.bold)),
                    )
                  ],
                ),
              );
            } else if (state is AuthError) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(state.message, style: GoogleFonts.cairo(color: Colors.white)), backgroundColor: AppColors.error, behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
              );
            }
          },
          builder: (context, state) {
            return Stack(
              children: [
                SafeArea(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(height: 20.h),
                          FadeSlideTransition(
                            show: true,
                            child: Column(
                              children: [
                                Container(
                                  padding: EdgeInsets.all(16.r),
                                  decoration: BoxDecoration(
                                    gradient: AppColors.primaryGradient,
                                    shape: BoxShape.circle,
                                    boxShadow: [BoxShadow(color: AppColors.primary.withValues(alpha: 0.3), blurRadius: 20, offset: const Offset(0, 8))],
                                  ),
                                  child: Icon(Icons.lock_reset_rounded, size: 40.r, color: Colors.white),
                                ),
                                SizedBox(height: 20.h),
                                Text('هل نسيت كلمة المرور؟', textAlign: TextAlign.center, style: GoogleFonts.cairo(fontSize: 22.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                                SizedBox(height: 12.h),
                                Text('أدخل بريدك الإلكتروني وسنرسل لك رابطاً لإعادة تعيين كلمة مرور جديدة.', textAlign: TextAlign.center, style: GoogleFonts.cairo(fontSize: 14.sp, color: AppColors.textSecondary)),
                              ],
                            ),
                          ),
                          SizedBox(height: 40.h),

                          FadeSlideTransition(
                            show: true,
                            offsetBegin: const Offset(0, 0.06),
                            child: AnimatedGlassCard(
                              padding: EdgeInsets.all(24.w),
                              borderRadius: 24,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Text('البريد الإلكتروني', style: GoogleFonts.cairo(fontSize: 14.sp, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                  SizedBox(height: 8.h),
                                  TextFormField(
                                    controller: _emailController,
                                    keyboardType: TextInputType.emailAddress,
                                    textInputAction: TextInputAction.done,
                                    onFieldSubmitted: (_) => _submit(),
                                    decoration: const InputDecoration(hintText: 'example@email.com', prefixIcon: Icon(Icons.email_outlined)),
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) return 'يرجى إدخال البريد الإلكتروني';
                                      if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value.trim())) return 'يرجى إدخال بريد إلكتروني صالح';
                                      return null;
                                    },
                                  ),
                                  SizedBox(height: 28.h),
                                  ElevatedButton(onPressed: state is AuthLoading ? null : _submit, child: Text('إرسال الرابط', style: GoogleFonts.cairo(fontWeight: FontWeight.bold))),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (state is AuthLoading)
                  Container(
                    color: Colors.black.withValues(alpha: 0.3),
                    child: const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(AppColors.primary))),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}