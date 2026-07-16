import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/di/hive_boxes.dart';
import 'package:dose_mate/core/models/user_settings_model.dart';
import '../../../../core/theme/app_animations.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<Map<String, dynamic>> _onboardingData = [
    {
      'title': 'لا تنس دواءك مرة أخرى',
      'description': 'تذكير ذكي بمواعيد الأدوية ومتابعة الالتزام بالعلاج بسهولة وأمان.',
      'icon': Icons.alarm_rounded,
      'gradient': AppColors.primaryGradient,
    },
    {
      'title': 'متابعة نسب الالتزام',
      'description': 'احصل على تقارير تفصيلية أسبوعية وشهرية لمدى التزامك بجرعاتك الطبية.',
      'icon': Icons.analytics_rounded,
      'gradient': AppColors.accentGradient,
    },
    {
      'title': 'رعاية كبار السن',
      'description': 'تنبيه جهات الاتصال في حال عدم تأكيد أخذ الجرعة خلال 30 دقيقة.',
      'icon': Icons.support_agent_rounded,
      'gradient': AppColors.successGradient,
    }
  ];

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.surfaceGradient),
        child: SafeArea(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 24.w, vertical: 16.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: () => _navigateToHome(context),
                    child: Text('تخطي', style: TextStyle(fontSize: 16.sp, color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
                  ),
                ),

                SizedBox(height: 20.h),

                Expanded(
                  flex: 4,
                  child: Center(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 400),
                      transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                      child: Container(
                        key: ValueKey<int>(_currentPage),
                        width: 200.h,
                        height: 200.h,
                        decoration: BoxDecoration(
                          gradient: _onboardingData[_currentPage]['gradient'] as LinearGradient,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: AppColors.primary.withValues(alpha: 0.2), blurRadius: 40, offset: const Offset(0, 16)),
                          ],
                        ),
                        child: Icon(_onboardingData[_currentPage]['icon'] as IconData, size: 80.sp, color: Colors.white),
                      ),
                    ),
                  ),
                ),

                Expanded(
                  flex: 3,
                  child: PageView.builder(
                    controller: _pageController,
                    onPageChanged: (index) => setState(() => _currentPage = index),
                    itemCount: _onboardingData.length,
                    itemBuilder: (context, index) {
                      return FadeSlideTransition(
                        show: true,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              _onboardingData[index]['title']!,
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 24.sp, fontWeight: FontWeight.bold, color: AppColors.textPrimary, height: 1.4, letterSpacing: -0.3),
                            ),
                            SizedBox(height: 12.h),
                            Padding(
                              padding: EdgeInsets.symmetric(horizontal: 16.w),
                              child: Text(
                                _onboardingData[index]['description']!,
                                textAlign: TextAlign.center,
                                style: TextStyle(fontSize: 15.sp, color: AppColors.textSecondary, height: 1.6),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _onboardingData.length,
                    (index) => AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: EdgeInsets.symmetric(horizontal: 4.w),
                      width: _currentPage == index ? 32.w : 8.w,
                      height: 8.w,
                      decoration: BoxDecoration(
                        color: _currentPage == index ? AppColors.primary : AppColors.border,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),

                SizedBox(height: 32.h),

                ElevatedButton(
                  onPressed: () {
                    if (_currentPage < _onboardingData.length - 1) {
                      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.easeInOut);
                    } else {
                      _navigateToHome(context);
                    }
                  },
                  child: Text(
                    _currentPage == _onboardingData.length - 1 ? 'ابدأ الآن' : 'التالي',
                    style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),

                SizedBox(height: 16.h),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _navigateToHome(BuildContext context) {
    final settingsBox = HiveBoxes.userSettings.get<UserSettingsModel>();
    final settings = settingsBox.get('settings') ?? const UserSettingsModel();
    settingsBox.put('settings', settings.copyWith(hasSeenOnboarding: true));
    final user = FirebaseAuth.instance.currentUser;
    final route = user != null ? '/app_layout' : '/login';
    Navigator.pushReplacementNamed(context, route);
  }
}