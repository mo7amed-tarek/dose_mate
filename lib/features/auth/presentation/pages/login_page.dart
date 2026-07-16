import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/theme/app_animations.dart';
import '../../../../core/widgets/animated_glass_card.dart';
import '../cubit/auth_cubit.dart';
import '../cubit/auth_state.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (_formKey.currentState!.validate()) {
      context.read<AuthCubit>().signIn(
            email: _emailController.text.trim(),
            password: _passwordController.text,
          );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocConsumer<AuthCubit, AuthState>(
        listener: (context, state) {
          if (state is Authenticated) {
            Navigator.pushNamedAndRemoveUntil(context, '/app_layout', (route) => false);
          } else if (state is AuthError) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.message, style: GoogleFonts.cairo(color: Colors.white)),
                backgroundColor: AppColors.error,
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            );
          }
        },
        builder: (context, state) {
          return Container(
            decoration: const BoxDecoration(gradient: AppColors.surfaceGradient),
            child: SafeArea(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 20.h),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SizedBox(height: 40.h),

                      FadeSlideTransition(
                        show: true,
                        offsetBegin: const Offset(0, 0.04),
                        child: Column(
                          children: [
                            Container(
                              padding: EdgeInsets.all(16.r),
                              decoration: BoxDecoration(
                                gradient: AppColors.primaryGradient,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primary.withValues(alpha: 0.3),
                                    blurRadius: 20,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Icon(Icons.medical_services_outlined, size: 48.r, color: Colors.white),
                            ),
                            SizedBox(height: 20.h),
                            Text(
                              'مرحباً بك في DoseMate',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(
                                fontSize: 26.sp,
                                fontWeight: FontWeight.bold,
                                color: AppColors.textPrimary,
                                letterSpacing: -0.5,
                              ),
                            ),
                            SizedBox(height: 8.h),
                            Text(
                              'سجّل الدخول لتتبع مواعيد أدويتك وحالتك الصحية',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(fontSize: 14.sp, color: AppColors.textSecondary),
                            ),
                          ],
                        ),
                      ),

                      SizedBox(height: 32.h),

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
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(hintText: 'example@email.com', prefixIcon: Icon(Icons.email_outlined)),
                                validator: (value) {
                                  if (value == null || value.trim().isEmpty) return 'يرجى إدخال البريد الإلكتروني';
                                  if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(value.trim())) return 'يرجى إدخال بريد إلكتروني صالح';
                                  return null;
                                },
                              ),
                              SizedBox(height: 20.h),

                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text('كلمة المرور', style: GoogleFonts.cairo(fontSize: 14.sp, fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
                                  GestureDetector(
                                    onTap: () => Navigator.pushNamed(context, '/forgot_password'),
                                    child: Text('نسيت كلمة المرور؟', style: GoogleFonts.cairo(fontSize: 12.sp, color: AppColors.primary, fontWeight: FontWeight.bold)),
                                  ),
                                ],
                              ),
                              SizedBox(height: 8.h),
                              TextFormField(
                                controller: _passwordController,
                                obscureText: _obscurePassword,
                                textInputAction: TextInputAction.done,
                                onFieldSubmitted: (_) => _submit(),
                                decoration: InputDecoration(
                                  hintText: '••••••••',
                                  prefixIcon: const Icon(Icons.lock_outline),
                                  suffixIcon: IconButton(
                                    icon: Icon(_obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                                  ),
                                ),
                                validator: (value) {
                                  if (value == null || value.isEmpty) return 'يرجى إدخال كلمة المرور';
                                  if (value.length < 6) return 'كلمة المرور يجب ألا تقل عن 6 أحرف';
                                  return null;
                                },
                              ),
                              SizedBox(height: 28.h),

                              ElevatedButton(
                                onPressed: state is AuthLoading ? null : _submit,
                                child: state is AuthLoading
                                    ? SizedBox(width: 24.w, height: 24.h, child: const CircularProgressIndicator(strokeWidth: 2.5, valueColor: AlwaysStoppedAnimation<Color>(Colors.white)))
                                    : const Text('تسجيل الدخول'),
                              ),
                            ],
                          ),
                        ),
                      ),

                      SizedBox(height: 24.h),

                      FadeSlideTransition(
                        show: true,
                        offsetBegin: const Offset(0, 0.06),
                        child: Row(
                          children: [
                            const Expanded(child: Divider(color: AppColors.border)),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Text('أو سجل الدخول عبر', style: GoogleFonts.cairo(fontSize: 12.sp, color: AppColors.textSecondary)),
                            ),
                            const Expanded(child: Divider(color: AppColors.border)),
                          ],
                        ),
                      ),
                      SizedBox(height: 20.h),

                      FadeSlideTransition(
                        show: true,
                        offsetBegin: const Offset(0, 0.06),
                        child: OutlinedButton(
                          onPressed: state is AuthLoading ? null : () => context.read<AuthCubit>().signInWithGoogle(),
                          style: OutlinedButton.styleFrom(side: const BorderSide(color: AppColors.border), backgroundColor: Colors.white),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.g_mobiledata_rounded, size: 30.r, color: Colors.red),
                              SizedBox(width: 8.w),
                              Text('حساب Google', style: GoogleFonts.cairo(color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
                            ],
                          ),
                        ),
                      ),
                      SizedBox(height: 32.h),

                      FadeSlideTransition(
                        show: true,
                        offsetBegin: const Offset(0, 0.06),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('ليس لديك حساب؟ ', style: GoogleFonts.cairo(fontSize: 14.sp, color: AppColors.textSecondary)),
                            GestureDetector(
                              onTap: () => Navigator.pushNamed(context, '/register'),
                              child: Text('إنشاء حساب جديد', style: GoogleFonts.cairo(fontSize: 14.sp, color: AppColors.primary, fontWeight: FontWeight.bold)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}