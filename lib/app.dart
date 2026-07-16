import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'core/di/injection_container.dart';
import 'core/theme/app_theme.dart';
import 'core/theme/app_animations.dart';
import 'features/onboarding/presentation/pages/onboarding_page.dart';
import 'features/auth/presentation/cubit/auth_cubit.dart';
import 'features/auth/presentation/pages/login_page.dart';
import 'features/auth/presentation/pages/register_page.dart';
import 'features/auth/presentation/pages/forgot_password_page.dart';
import 'features/home/presentation/pages/app_layout.dart';
import 'features/medication/presentation/pages/add_medication_page.dart';
import 'features/medication/presentation/pages/edit_medication_page.dart';
import 'features/medication/domain/entities/medication.dart';
import 'features/medication/presentation/cubit/medication_cubit.dart';
import 'features/medication/presentation/cubit/dose_log_cubit.dart';
import 'features/settings/presentation/pages/elderly_mode_page.dart';
import 'features/alarm/presentation/pages/alarm_reminder_page.dart';
import 'features/settings/presentation/pages/setup_guide_page.dart';
import 'features/emergency/presentation/pages/emergency_page.dart';
import 'features/emergency/presentation/cubit/emergency_contact_cubit.dart';
import 'features/vitals/presentation/pages/vitals_page.dart';
import 'features/vitals/presentation/cubit/vitals_cubit.dart';
import 'features/settings/presentation/pages/privacy_policy_page.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

class DoseMateApp extends StatelessWidget {
  final String initialRoute;
  const DoseMateApp({super.key, required this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(
          create: (_) => sl<AuthCubit>(),
        ),
        BlocProvider<MedicationCubit>(
          create: (_) => sl<MedicationCubit>()..loadMedications(),
        ),
        BlocProvider<DoseLogCubit>(
          create: (_) => sl<DoseLogCubit>()..loadLogsForDate(DateTime.now()),
        ),
        BlocProvider<EmergencyContactCubit>(
          create: (_) => sl<EmergencyContactCubit>(),
        ),
        BlocProvider<VitalsCubit>(
          create: (_) => sl<VitalsCubit>(),
        ),
      ],
      child: ScreenUtilInit(
        designSize: const Size(375, 812),
        minTextAdapt: true,
        splitScreenMode: true,
        builder: (context, child) {
          return MaterialApp(
            title: 'DoseMate',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            navigatorKey: navigatorKey,

            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],

            initialRoute: initialRoute,
            onGenerateRoute: (settings) {
              Widget page;
              switch (settings.name) {
                case '/edit_medication':
                  final medication = settings.arguments as Medication;
                  page = EditMedicationPage(medication: medication);
                  break;
                case '/onboarding':
                  page = const OnboardingPage();
                  break;
                case '/login':
                  page = const LoginPage();
                  break;
                case '/register':
                  page = const RegisterPage();
                  break;
                case '/forgot_password':
                  page = const ForgotPasswordPage();
                  break;
                case '/app_layout':
                  page = const AppLayout();
                  break;
                case '/add_medication':
                  page = const AddMedicationPage();
                  break;
                case '/elderly_mode':
                  page = const ElderlyModePage();
                  break;
                case '/alarm_reminder':
                  page = const AlarmReminderPage();
                  break;
                case '/setup_guide':
                  page = const SetupGuidePage();
                  break;
                case '/emergency':
                  page = const EmergencyPage();
                  break;
                case '/vitals':
                  page = const VitalsPage();
                  break;
                case '/privacy_policy':
                  page = const PrivacyPolicyPage();
                  break;
                default:
                  return null;
              }
              return SmoothPageRoute(page: page);
            },
          );
        },
      ),
    );
  }
}
