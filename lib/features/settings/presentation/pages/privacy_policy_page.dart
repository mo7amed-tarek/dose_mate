import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:dose_mate/core/constants/app_colors.dart';
import 'package:dose_mate/core/theme/app_animations.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        slivers: [
          // ──── Header ────
          SliverAppBar(
            expandedHeight: 180.h,
            pinned: true,
            backgroundColor: AppColors.primary,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_rounded,
                color: Colors.white,
              ),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color(0xFF2C6FAC),
                      Color(0xFF4A90D9),
                      Color(0xFF7BB8F0),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(height: 30.h),
                      Container(
                        width: 64.w,
                        height: 64.w,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.25),
                          ),
                        ),
                        child: Icon(
                          Icons.privacy_tip_outlined,
                          color: Colors.white,
                          size: 32.sp,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      Text(
                        'سياسة الخصوصية',
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(height: 4.h),
                      Text(
                        'آخر تحديث: يوليو 2026 — الإصدار 1.0.0',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: Colors.white.withValues(alpha: 0.8),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // ──── Content ────
          SliverPadding(
            padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 20.h),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Info chips
                _buildInfoChips(),
                SizedBox(height: 20.h),

                _buildSection(
                  icon: Icons.description_outlined,
                  title: 'مقدمة',
                  content:
                      'يُقدّم تطبيق DoseMate خدمات إدارة الأدوية وتذكير الجرعات ومتابعة المؤشرات الحيوية.'
                      '\n\nنحن نُدرك أهمية خصوصيتك ونلتزم بحماية بياناتك الشخصية. باستخدامك للتطبيق، فأنت توافق على الشروط الواردة في هذه السياسة.',
                ),
                SizedBox(height: 14.h),

                _buildSection(
                  icon: Icons.data_usage_rounded,
                  title: 'البيانات التي نجمعها',
                  bullets: [
                    'الاسم والبريد الإلكتروني عند إنشاء الحساب',
                    'بيانات الأدوية والجرعات التي تُدخلها يدوياً',
                    'المؤشرات الحيوية (ضغط الدم، السكر، النبض، الوزن)',
                    'جهات اتصال الطوارئ التي تضيفها',
                    'إعدادات التطبيق والتفضيلات الشخصية',
                    'سجلات الاستخدام لأغراض التحسين والدعم الفني',
                  ],
                  highlight:
                      '🔒 لا نجمع بيانات طبية من أجهزة خارجية، ولا نشاركها لأغراض تجارية.',
                ),
                SizedBox(height: 14.h),

                _buildSection(
                  icon: Icons.settings_outlined,
                  title: 'كيف نستخدم بياناتك',
                  bullets: [
                    'تشغيل خدمة التذكير بمواعيد الأدوية',
                    'حفظ بياناتك ومزامنتها عبر أجهزتك المختلفة',
                    'توليد تقارير الالتزام بالعلاج والمؤشرات الحيوية',
                    'تحسين أداء التطبيق وتجربة المستخدم',
                    'الدعم الفني عند الحاجة',
                  ],
                ),
                SizedBox(height: 14.h),

                _buildSection(
                  icon: Icons.shield_outlined,
                  title: 'تخزين البيانات وحمايتها',
                  content:
                      'تُخزَّن بيانات حسابك على خوادم Google Firebase المحمية بمعايير أمان عالية المستوى وتشفير SSL/TLS. تُخزَّن البيانات المحلية على جهازك باستخدام Hive المشفّرة.',
                  bullets: [
                    'تشفير البيانات أثناء النقل والتخزين',
                    'حماية الحساب بكلمة مرور أو Google Sign-In',
                    'صلاحية الوصول محدودة بالمستخدم المصادَق عليه فقط',
                    'لا يتمكن أحد سواك من رؤية بياناتك الخاصة',
                  ],
                ),
                SizedBox(height: 14.h),

                _buildSection(
                  icon: Icons.link_rounded,
                  title: 'الأطراف الثالثة',
                  bullets: [
                    'Firebase (Google): التحقق من الهوية، قاعدة البيانات السحابية',
                    'Google Sign-In: تسجيل الدخول السريع عبر حساب Google',
                  ],
                  highlight:
                      '📌 لا نبيع بياناتك لأي طرف ثالث لأغراض تجارية أو إعلانية.',
                ),
                SizedBox(height: 14.h),

                _buildSection(
                  icon: Icons.child_care_rounded,
                  title: 'خصوصية الأطفال',
                  content:
                      'لا يستهدف التطبيق الأطفال دون سن 13 عاماً ولا يجمع بيانات منهم عن قصد. إذا اكتشفت أن طفلاً قدّم معلوماته، فيرجى التواصل معنا فوراً لحذفها.',
                ),
                SizedBox(height: 14.h),

                _buildSection(
                  icon: Icons.verified_user_outlined,
                  title: 'حقوق المستخدم',
                  bullets: [
                    'الوصول إلى بياناتك الشخصية ومراجعتها',
                    'تعديل أو تصحيح معلوماتك من داخل التطبيق',
                    'حذف حسابك وجميع بياناتك بصورة نهائية',
                    'طلب نسخة من بياناتك',
                    'إيقاف المزامنة السحابية في أي وقت',
                  ],
                ),
                SizedBox(height: 14.h),

                _buildSection(
                  icon: Icons.notifications_outlined,
                  title: 'الإشعارات',
                  content:
                      'يطلب التطبيق إذن الإشعارات لإرسال تذكيرات مواعيد الأدوية. يمكنك تعطيلها من إعدادات التطبيق أو جهازك في أي وقت.',
                ),
                SizedBox(height: 14.h),

                _buildSection(
                  icon: Icons.update_rounded,
                  title: 'التحديثات على هذه السياسة',
                  content:
                      'قد نُحدّث هذه السياسة من وقت لآخر. عند إجراء تغييرات جوهرية، سنُخطرك عبر التطبيق. استمرارك في الاستخدام بعد التحديث يعني قبولك للسياسة المُحدَّثة.',
                ),
                SizedBox(height: 20.h),

                // Contact card
                _buildContactCard(context),
                SizedBox(height: 30.h),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoChips() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: AppColors.primaryLight,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.borderLight),
      ),
      child: Wrap(
        spacing: 16.w,
        runSpacing: 8.h,
        children: [
          _chip(Icons.calendar_today_outlined, 'يوليو 2026'),
          _chip(Icons.phone_android_rounded, 'Android و iOS'),
          _chip(Icons.tag_rounded, 'الإصدار 1.0.0'),
        ],
      ),
    );
  }

  Widget _chip(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.primary),
        SizedBox(width: 4.w),
        Text(
          label,
          style: TextStyle(
            fontSize: 12.sp,
            color: AppColors.primary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildSection({
    required IconData icon,
    required String title,
    String? content,
    List<String>? bullets,
    String? highlight,
  }) {
    return FadeSlideTransition(
      show: true,
      offsetBegin: const Offset(0, 0.04),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.borderLight),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        padding: EdgeInsets.all(18.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Title row
            Row(
              children: [
                Container(
                  width: 36.w,
                  height: 36.w,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.primary, size: 18.sp),
                ),
                SizedBox(width: 10.w),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            if (content != null) ...[
              SizedBox(height: 12.h),
              Text(
                content,
                style: TextStyle(
                  fontSize: 13.5.sp,
                  color: AppColors.textSecondary,
                  height: 1.7,
                ),
              ),
            ],
            if (bullets != null && bullets.isNotEmpty) ...[
              SizedBox(height: 12.h),
              ...bullets.map((b) => _buildBullet(b)),
            ],
            if (highlight != null) ...[
              SizedBox(height: 12.h),
              Container(
                padding: EdgeInsets.all(12.w),
                decoration: BoxDecoration(
                  color: AppColors.primaryLight,
                  borderRadius: BorderRadius.circular(10),
                  border: Border(
                    right: BorderSide(color: AppColors.primary, width: 3),
                  ),
                ),
                child: Text(
                  highlight,
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBullet(String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: EdgeInsets.only(top: 5.h, left: 8.w),
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 13.sp,
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContactCard(BuildContext context) {
    return Container(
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
      padding: EdgeInsets.all(24.w),
      child: Column(
        children: [
          Icon(Icons.email_outlined, color: Colors.white, size: 36.sp),
          SizedBox(height: 12.h),
          Text(
            'تواصل معنا',
            style: TextStyle(
              fontSize: 18.sp,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 6.h),
          Text(
            'هل لديك استفسار حول سياسة الخصوصية؟',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.sp,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          SizedBox(height: 16.h),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final uri = Uri.parse('https://mo7amed-tarek.github.io/dosemate-privacy-policy/');
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 24.w,
                    vertical: 12.h,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.open_in_new_rounded,
                        color: Colors.white,
                        size: 18.sp,
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        'عرض سياسة الخصوصية أونلاين',
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          SizedBox(height: 12.h),
          Container(
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () async {
                  final uri = Uri.parse('mailto:info@planettechs.net');
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                },
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: 24.w,
                    vertical: 12.h,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.mail_outline_rounded,
                        color: Colors.white,
                        size: 18.sp,
                      ),
                      SizedBox(width: 8.w),
                      Text(
                        'info@planettechs.net',
                        style: TextStyle(
                          fontSize: 14.sp,
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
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
