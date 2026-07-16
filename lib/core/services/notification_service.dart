import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../features/medication/data/models/medication_mapper.dart';
import '../../features/medication/data/models/medication_model.dart';
import '../../features/medication/domain/entities/medication.dart';
import '../di/hive_boxes.dart';
import '../services/user_settings_reader.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static FlutterLocalNotificationsPlugin get notificationsPlugin => _notificationsPlugin;

  static GlobalKey<NavigatorState>? navigatorKey;

  static bool _exactAlarmsGranted = false;

  static final Set<String> notifiedDoses = {};



  static const _alarmChannel = MethodChannel('com.dose_mate/alarm');

  static Future<bool> refreshExactAlarmPermission() async {
    if (!Platform.isAndroid) {
      _exactAlarmsGranted = true;
      return true;
    }
    try {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await androidPlugin?.requestExactAlarmsPermission();
      if (granted == true && _exactAlarmsGranted == false) {
        _exactAlarmsGranted = true;
        debugPrint('NotificationService: Exact alarm permission GRANTED – rescheduling all');
        unawaited(rescheduleAllMedications());
      } else {
        _exactAlarmsGranted = granted ?? false;
      }
      return _exactAlarmsGranted;
    } catch (e) {
      debugPrint('NotificationService: refreshExactAlarmPermission error: $e');
      return false;
    }
  }

  static int stableNotificationId(String medicationId, int doseIndex) {
    final base = medicationId.hashCode & 0x7FFFFFFF;
    return (base % 90000) * 10 + doseIndex;
  }

  static int _medBaseId(String medicationId) {
    final base = medicationId.hashCode & 0x7FFFFFFF;
    return (base % 90000) * 10;
  }

  static Future<void> init({GlobalKey<NavigatorState>? navKey}) async {
    navigatorKey = navKey;
    tz.initializeTimeZones();

    try {
      final String currentTimeZone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(currentTimeZone));
    } catch (e) {
      debugPrint('NotificationService: Failed to set local timezone: $e');
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _notificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
      onDidReceiveBackgroundNotificationResponse:
          _onNotificationTappedBackground,
    );

    if (Platform.isAndroid) {
      final androidPlugin = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (androidPlugin != null) {
        final notifGranted = await androidPlugin
            .requestNotificationsPermission();
        debugPrint(
          'NotificationService: POST_NOTIFICATIONS granted = $notifGranted',
        );

        final exactGranted = await androidPlugin.requestExactAlarmsPermission();
        _exactAlarmsGranted = exactGranted ?? false;
        debugPrint(
          'NotificationService: Exact alarms granted = $_exactAlarmsGranted',
        );

        await _ensureNotificationChannel(androidPlugin);
      }
    } else {
      _exactAlarmsGranted = true;
    }

    await handleLaunchNotification();

    _alarmChannel.setMethodCallHandler((call) async {
      if (call.method == 'onAlarmTriggered') {
        debugPrint('NotificationService: onAlarmTriggered received from Kotlin!');
        _openAlarmPage(null);
      }
    });

    if (Platform.isAndroid) {
      await requestSystemPermissions();
      await checkAndRequestOverlayPermission();
    }
  }

  static Future<void> requestSystemPermissions() async {
    try {
      await _alarmChannel.invokeMethod('requestFullScreenIntent');
    } catch (e) {
      debugPrint('NotificationService: requestSystemPermissions error: $e');
    }
  }

  static Future<bool> hasOverlayPermission() async {
    if (!Platform.isAndroid) return true;
    try {
      final result = await _alarmChannel.invokeMethod<bool>('hasOverlayPermission');
      return result ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> checkAndRequestOverlayPermission() async {
    if (!Platform.isAndroid) return;
    try {
      final has = await hasOverlayPermission();
      if (!has) {
        debugPrint('NotificationService: Overlay permission missing – requesting...');
        await _alarmChannel.invokeMethod('requestOverlayPermission');
      } else {
        debugPrint('NotificationService: Overlay permission already granted ✓');
      }
    } catch (e) {
      debugPrint('NotificationService: checkAndRequestOverlayPermission error: $e');
    }
  }

  static Future<void> _ensureNotificationChannel(
    AndroidFlutterLocalNotificationsPlugin plugin,
  ) async {
    try {
      // Channel للإشعارات الكاملة (صوت + هزاز)
      await plugin.createNotificationChannel(
        const AndroidNotificationChannel(
          'dose_mate_alarm_channel',
          'DoseMate Alarm',
          description: 'تنبيهات مواعيد الجرعات - شاشة كاملة',
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
      // Channel للتذكيرات المجدولة (بدون صوت - الصوت من AlarmForegroundService)
      await plugin.createNotificationChannel(
        const AndroidNotificationChannel(
          'dose_mate_alarm_channel_silent',
          'DoseMate Alarm Reminders',
          description: 'تنبيهات مواعيد الجرعات صامتة',
          importance: Importance.low,
          playSound: false,
          enableVibration: false,
        ),
      );
      debugPrint('NotificationService: Channels created/verified successfully');
    } catch (e) {
      debugPrint('NotificationService: Error creating channel: $e');
    }
  }

  static Future<bool> sendDelayedTestNotification() async {
    final scheduledDate = DateTime.now().add(const Duration(seconds: 10));
    try {
      await scheduleAlarmNotification(
        id: 888888,
        title: '🔔 اختبار alarmClock',
        body: 'إذا رأيت هذه الرسالة فـ alarmClock يعمل على جهازك ✅',
        scheduledDate: scheduledDate,
        payload: null,
      );
      debugPrint(
        'NotificationService: Delayed test scheduled for $scheduledDate',
      );
      return true;
    } catch (e) {
      debugPrint('NotificationService: Delayed test failed: $e');
      return false;
    }
  }

  static Future<bool> sendTestNotification() async {
    try {
      await _notificationsPlugin.show(
        999999,
        '🔔 إشعار اختبار DoseMate',
        'إذا رأيت هذه الرسالة، فالإشعارات تعمل بشكل صحيح ✅',
        const NotificationDetails(
          android: AndroidNotificationDetails(
            'dose_mate_alarm_channel',
            'DoseMate Alarm',
            channelDescription: 'تنبيهات مواعيد الجرعات',
            importance: Importance.max,
            priority: Priority.max,
            playSound: true,
            enableVibration: true,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            presentBadge: true,
            interruptionLevel: InterruptionLevel.timeSensitive,
          ),
        ),
      );
      debugPrint('NotificationService: Test notification sent successfully');
      return true;
    } catch (e) {
      debugPrint('NotificationService: Test notification failed: $e');
      return false;
    }
  }

  static Future<void> handleLaunchNotification() async {
    final details = await _notificationsPlugin
        .getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp != true) return;

    final payload = details!.notificationResponse?.payload;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _openAlarmPage(payload);
    });
  }

  static Future<void> rescheduleAllMedications() async {
    if (!UserSettingsReader.notificationsEnabled) {
      debugPrint(
        'NotificationService: Skipped reschedule — notifications disabled',
      );
      return;
    }
    debugPrint('NotificationService: Starting rescheduleAll...');
    try {
      await cancelAllNotifications();
      final medsBox = Hive.box<MedicationModel>(HiveBoxes.medications.name);
      final count = medsBox.values.length;
      debugPrint('NotificationService: Found $count medications in Hive');

      final now = DateTime.now();
      DateTime? nextServiceAlarm;

      for (final model in medsBox.values) {
        debugPrint(
          'NotificationService: Rescheduling ${model.name} (${model.id})',
        );
        final med = model.toEntity();
        await scheduleMedicationNotifications(med);

        if (med.isActive && med.isScheduledToday) {
          for (final dt in med.doseTimes) {
            var dose = DateTime(now.year, now.month, now.day, dt.hour, dt.minute);
            if (dose.isBefore(now)) dose = dose.add(const Duration(days: 1));
            if (nextServiceAlarm == null || dose.isBefore(nextServiceAlarm)) {
              nextServiceAlarm = dose;
            }
          }
        }
      }

      if (Platform.isAndroid) {
        DateTime? soonestSnooze;
        try {
          final snoozeBox = await Hive.openBox('snoozed_doses');
          for (final val in snoozeBox.values) {
            if (val is String) {
              final st = DateTime.parse(val);
              if (st.isAfter(now)) {
                if (soonestSnooze == null || st.isBefore(soonestSnooze)) {
                  soonestSnooze = st;
                }
              }
            }
          }
        } catch (e) {
          debugPrint('NotificationService: error reading snoozeBox: $e');
        }

        if (soonestSnooze != null) {
          if (nextServiceAlarm == null || soonestSnooze.isBefore(nextServiceAlarm)) {
            nextServiceAlarm = soonestSnooze;
            debugPrint('NotificationService: Snooze alarm is sooner, scheduling for $nextServiceAlarm');
          }
        }

        await updateNextAlarmTime(nextServiceAlarm);
      }

      debugPrint('NotificationService: RescheduleAll completed');
    } catch (e) {
      debugPrint('NotificationService: Error rescheduling medications: $e');
    }
  }

  static bool isAlarmPageVisible = false;

  static void _onNotificationTapped(NotificationResponse response) {
    debugPrint('Notification tapped: ${response.payload}');
    _openAlarmPage(response.payload);
  }

  static void _openAlarmPage(String? payload) {
    final navigator = navigatorKey?.currentState;
    if (navigator == null) return;
    if (isAlarmPageVisible) {
      debugPrint('NotificationService: Alarm page is already open, ignoring duplicate launch');
      return;
    }
    isAlarmPageVisible = true;
    // نستخدم route.isFirst بدلاً من البحث عن '/app_layout' لتفادي
    // شاشة فارغة لو المستخدم في login/onboarding وما فيش app_layout في الـ stack
    navigator.pushNamedAndRemoveUntil(
      '/alarm_reminder',
      (route) => route.isFirst,
      arguments: payload,
    );
  }

  static int _retryId(int baseId, int retryIndex) =>
      baseId + 1000 * (retryIndex + 1);

  static const List<int> _retryDelaysMinutes = [1, 3, 5];

  static Future<void> cancelAlarmNotification(int id) async {
    try {
      await _notificationsPlugin.cancel(id);
    } catch (e) {
      debugPrint('Error cancelling alarm notification: $e');
    }
  }

  static Future<void> cancelMedicationRetries(
    String medicationId,
    int doseIndex,
  ) async {
    final baseId = stableNotificationId(medicationId, doseIndex);
    for (int j = 0; j < _retryDelaysMinutes.length; j++) {
      await cancelAlarmNotification(_retryId(baseId, j));
    }
  }

  static Future<void> cancelAllRetriesForMedication(Medication med) async {
    final baseId = _medBaseId(med.id);
    for (int j = 0; j < _retryDelaysMinutes.length; j++) {
      final retryBase = baseId + 1000 * (j + 1);
      for (int i = 0; i < 500; i++) {
        try {
          await _notificationsPlugin.cancel(retryBase + i);
        } catch (_) {
          break;
        }
      }
    }
  }

  static Future<void> scheduleAlarmNotification({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    String? payload,
    DateTimeComponents? matchDateTimeComponents,
  }) async {
    if (!UserSettingsReader.notificationsEnabled &&
        payload != 'elderly_escalation') {
      return;
    }

    final now = DateTime.now();
    final scheduled = scheduledDate.isBefore(now)
        ? scheduledDate.add(const Duration(days: 1))
        : scheduledDate;

    AndroidScheduleMode mode;
    if (_exactAlarmsGranted) {
      mode = AndroidScheduleMode.alarmClock;
      debugPrint('NotificationService: using alarmClock mode for id=$id');
    } else {
      mode = AndroidScheduleMode.inexactAllowWhileIdle;
      debugPrint('NotificationService: using inexactAllowWhileIdle for id=$id (exact not granted)');
    }

    // تفاصيل iOS — نستخدم alarm_sound.caf كملف صوت (يجب إضافته في ios/Runner/)
    // إذا الملف مش موجود، iOS هيستخدم الصوت الافتراضي تلقائياً
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
      sound: 'alarm_sound.caf',
      interruptionLevel: InterruptionLevel.timeSensitive,
    );

    final androidDetails = AndroidNotificationDetails(
      'dose_mate_alarm_channel_silent',
      'DoseMate Alarm Reminders',
      channelDescription: 'تنبيهات مواعيد الجرعات صامتة',
      importance: Importance.low,
      priority: Priority.low,
      playSound: false,
      enableVibration: false,
      fullScreenIntent: false,
      category: AndroidNotificationCategory.reminder,
      visibility: NotificationVisibility.public,
      icon: '@mipmap/ic_launcher',
      ongoing: false,
      autoCancel: true,
      styleInformation: BigTextStyleInformation(body),
    );

    try {
      await _notificationsPlugin.zonedSchedule(
        id,
        title,
        body,
        tz.TZDateTime.from(scheduled, tz.local),
        NotificationDetails(android: androidDetails, iOS: iosDetails),
        payload: payload,
        androidScheduleMode: mode,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.absoluteTime,
        matchDateTimeComponents: matchDateTimeComponents,
      );
      debugPrint('NotificationService: Scheduled id=$id for $scheduled (mode=$mode)');
    } catch (e) {
      debugPrint('NotificationService: Schedule failed for id=$id: $e');
      if (mode == AndroidScheduleMode.alarmClock) {
        debugPrint('NotificationService: Falling back to inexactAllowWhileIdle for id=$id');
        try {
          await _notificationsPlugin.zonedSchedule(
            id, title, body,
            tz.TZDateTime.from(scheduled, tz.local),
            NotificationDetails(android: AndroidNotificationDetails(
              'dose_mate_alarm_channel_silent', 'DoseMate Alarm Reminders',
              channelDescription: 'تنبيهات مواعيد الجرعات صامتة',
              importance: Importance.low, priority: Priority.low,
              playSound: false, enableVibration: false,
              fullScreenIntent: false,
              category: AndroidNotificationCategory.reminder,
              visibility: NotificationVisibility.public,
              icon: '@mipmap/ic_launcher',
              ongoing: false, autoCancel: true,
              styleInformation: BigTextStyleInformation(body),
            ), iOS: iosDetails),
            payload: payload,
            androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: matchDateTimeComponents,
          );
          debugPrint('NotificationService: Fallback success for id=$id');
        } catch (e2) {
          debugPrint('NotificationService: Fallback ALSO failed for id=$id: $e2');
        }
      }
    }
  }

  static List<DateTime> _getUpcomingDoseDates(Medication med, {int maxDays = 60}) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dates = <DateTime>[];
    for (int day = 0; day < maxDays && dates.length < 100; day++) {
      final date = today.add(Duration(days: day));
      if (!med.isScheduledOn(date)) continue;
      for (final dt in med.doseTimes) {
        final doseTime = DateTime(date.year, date.month, date.day, dt.hour, dt.minute);
        if (doseTime.isAfter(now) || doseTime.isAtSameMomentAs(now)) {
          dates.add(doseTime);
        }
      }
    }
    return dates;
  }

  static Future<void> _scheduleDoseNotification({
    required Medication med,
    required int doseIndex,
    required DateTime scheduledDate,
    required DateTimeComponents? repeatComponent,
  }) async {
    final notificationId = stableNotificationId(med.id, doseIndex);

    debugPrint(
      'NotificationService: Scheduling ${med.name} dose $doseIndex -> id=$notificationId at $scheduledDate (repeat=$repeatComponent)',
    );

    try {
      await scheduleAlarmNotification(
        id: notificationId,
        title: '💊 حان موعد جرعتك',
        body: 'حان وقت أخذ دواء: ${med.name}',
        scheduledDate: scheduledDate,
        payload: med.id,
        matchDateTimeComponents: repeatComponent,
      );

      for (int j = 0; j < _retryDelaysMinutes.length; j++) {
        final retryDate = scheduledDate.add(
          Duration(minutes: _retryDelaysMinutes[j]),
        );
        await scheduleAlarmNotification(
          id: _retryId(notificationId, j),
          title: '🔔 تذكير - حان موعد جرعتك',
          body: 'لم يتم تأكيد جرعة ${med.name} بعد!',
          scheduledDate: retryDate,
          payload: med.id,
          matchDateTimeComponents: repeatComponent,
        );
      }

      if (UserSettingsReader.isElderlyModeEnabled) {
        await scheduleElderlyEscalationNotification(
          baseNotificationId: notificationId,
          medicationName: med.name,
          doseTime: scheduledDate,
        );
      }
    } catch (e) {
      debugPrint('Error scheduling alarm for ${med.name}: $e');
    }
  }

  static Future<void> scheduleMedicationNotifications(Medication med) async {
    if (!UserSettingsReader.notificationsEnabled) return;
    if (!med.isActive || med.isExpired) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);

    switch (med.scheduleType) {
      case ScheduleType.daily:
        for (int i = 0; i < med.doseTimes.length; i++) {
          final dt = med.doseTimes[i];
          var scheduledDate = DateTime(today.year, today.month, today.day, dt.hour, dt.minute);
          if (scheduledDate.isBefore(now)) {
            scheduledDate = scheduledDate.add(const Duration(days: 1));
          }
          await _scheduleDoseNotification(
            med: med,
            doseIndex: i,
            scheduledDate: scheduledDate,
            repeatComponent: DateTimeComponents.time,
          );
        }
        break;

      case ScheduleType.weekly:
        final weekDays = med.daysOfWeek;
        if (weekDays == null || weekDays.isEmpty) {
          for (int i = 0; i < med.doseTimes.length; i++) {
            final dt = med.doseTimes[i];
            var scheduledDate = DateTime(today.year, today.month, today.day, dt.hour, dt.minute);
            if (scheduledDate.isBefore(now)) {
              scheduledDate = scheduledDate.add(const Duration(days: 1));
            }
            await _scheduleDoseNotification(
              med: med,
              doseIndex: i,
              scheduledDate: scheduledDate,
              repeatComponent: DateTimeComponents.time,
            );
          }
        } else {
          for (final weekday in weekDays) {
            for (int i = 0; i < med.doseTimes.length; i++) {
              final dt = med.doseTimes[i];
              var scheduledDate = DateTime(today.year, today.month, today.day, dt.hour, dt.minute);
              while (scheduledDate.weekday != weekday) {
                scheduledDate = scheduledDate.add(const Duration(days: 1));
              }
              if (scheduledDate.isBefore(now)) {
                scheduledDate = scheduledDate.add(const Duration(days: 7));
              }
              // Use unique ID per weekday: shift by weekday to avoid collision
              final adjustedId = stableNotificationId(med.id, i * 10 + weekday);
              final notificationId = adjustedId;
              debugPrint(
                'NotificationService: Weekly scheduling ${med.name} dose $i weekday=$weekday -> id=$notificationId at $scheduledDate',
              );
              try {
                await scheduleAlarmNotification(
                  id: notificationId,
                  title: '💊 حان موعد جرعتك',
                  body: 'حان وقت أخذ دواء: ${med.name}',
                  scheduledDate: scheduledDate,
                  payload: med.id,
                  matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
                );
                for (int j = 0; j < _retryDelaysMinutes.length; j++) {
                  final retryDate = scheduledDate.add(
                    Duration(minutes: _retryDelaysMinutes[j]),
                  );
                  await scheduleAlarmNotification(
                    id: _retryId(notificationId, j),
                    title: '🔔 تذكير - حان موعد جرعتك',
                    body: 'لم يتم تأكيد جرعة ${med.name} بعد!',
                    scheduledDate: retryDate,
                    payload: med.id,
                    matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
                  );
                }
                if (UserSettingsReader.isElderlyModeEnabled) {
                  await scheduleElderlyEscalationNotification(
                    baseNotificationId: notificationId,
                    medicationName: med.name,
                    doseTime: scheduledDate,
                  );
                }
              } catch (e) {
                debugPrint('Error scheduling weekly alarm for ${med.name}: $e');
              }
            }
          }
        }
        break;

      case ScheduleType.interval:
        final upcoming = _getUpcomingDoseDates(med, maxDays: 90);
        for (int i = 0; i < upcoming.length; i++) {
          final doseTime = upcoming[i];
          final doseIndex = i % med.doseTimes.length;
          // Use a unique ID per occurrence via date offset
          final dayOffset = doseTime.difference(today).inDays;
          final uniqueId = stableNotificationId(med.id, doseIndex) + dayOffset * 10;
          if (uniqueId <= 0) continue;
          try {
            await scheduleAlarmNotification(
              id: uniqueId,
              title: '💊 حان موعد جرعتك',
              body: 'حان وقت أخذ دواء: ${med.name}',
              scheduledDate: doseTime,
              payload: med.id,
            );
            for (int j = 0; j < _retryDelaysMinutes.length; j++) {
              final retryDate = doseTime.add(
                Duration(minutes: _retryDelaysMinutes[j]),
              );
              await scheduleAlarmNotification(
                id: _retryId(uniqueId, j),
                title: '🔔 تذكير - حان موعد جرعتك',
                body: 'لم يتم تأكيد جرعة ${med.name} بعد!',
                scheduledDate: retryDate,
                payload: med.id,
              );
            }
          } catch (e) {
            debugPrint('Error scheduling interval alarm for ${med.name}: $e');
          }
        }
        break;

      case ScheduleType.monthly:
        for (int i = 0; i < med.doseTimes.length; i++) {
          final dt = med.doseTimes[i];
          var scheduledDate = DateTime(today.year, today.month, med.monthlyDay ?? today.day, dt.hour, dt.minute);
          if (scheduledDate.isBefore(now)) {
            scheduledDate = DateTime(today.year, today.month + 1, med.monthlyDay ?? today.day, dt.hour, dt.minute);
          }
          await _scheduleDoseNotification(
            med: med,
            doseIndex: i,
            scheduledDate: scheduledDate,
            repeatComponent: DateTimeComponents.dayOfMonthAndTime,
          );
        }
        break;
    }
  }

  static Future<void> scheduleElderlyEscalationNotification({
    required int baseNotificationId,
    required String medicationName,
    required DateTime doseTime,
  }) async {
    final contacts = UserSettingsReader.enabledEmergencyContacts;
    if (contacts.isEmpty) return;

    final escalationTime = doseTime.add(const Duration(minutes: 30));
    if (escalationTime.isBefore(DateTime.now())) return;

    final contactNames = contacts.map((c) => c.name).join('، ');

    await scheduleAlarmNotification(
      id: baseNotificationId + 50000,
      title: '🚨 تنبيه لأقارب المريض',
      body:
          'لم يؤكد المريض أخذ $medicationName. يرجى التواصل مع: $contactNames',
      scheduledDate: escalationTime,
      payload: 'elderly_escalation',
    );
  }

  static Future<void> cancelElderlyEscalation(int baseNotificationId) async {
    try {
      await _notificationsPlugin.cancel(baseNotificationId + 50000);
    } catch (e) {
      debugPrint('Error cancelling elderly escalation: $e');
    }
  }

  static Future<void> cancelMedicationNotifications(Medication med) async {
    final baseId = _medBaseId(med.id);
    // Cancel base IDs for all dose times + weekly/monthly/interval variants
    for (int i = 0; i < 500; i++) {
      try {
        await _notificationsPlugin.cancel(baseId + i);
      } catch (_) {
        break;
      }
    }
    // Cancel retries (at baseId + 1000, +2000, +3000)
    for (int j = 0; j < _retryDelaysMinutes.length; j++) {
      final retryBase = baseId + 1000 * (j + 1);
      for (int i = 0; i < 500; i++) {
        try {
          await _notificationsPlugin.cancel(retryBase + i);
        } catch (_) {
          break;
        }
      }
    }
    // Cancel elderly escalation (broader range for weekly/monthly variants)
    for (int i = 0; i < 500; i++) {
      try {
        await _notificationsPlugin.cancel(baseId + 50000 + i);
      } catch (_) {
        break;
      }
    }
  }

  static Future<void> cancelAllNotifications() async {
    await _notificationsPlugin.cancelAll();
  }

  static Future<void> cancelDoseNotifications(String medicationId, int doseIndex) async {
    final nid = stableNotificationId(medicationId, doseIndex);
    await _notificationsPlugin.cancel(nid);
    await cancelMedicationRetries(medicationId, doseIndex);
    await cancelElderlyEscalation(nid);
  }

  static Future<void> cancelAllNotificationsForMedication(String medicationId) async {
    final baseId = _medBaseId(medicationId);
    for (int i = 0; i < 500; i++) {
      try { await _notificationsPlugin.cancel(baseId + i); } catch (_) { break; }
    }
  }

  // -------------------------------------------------------------------------
  // Foreground Service – Background Alarm
  // -------------------------------------------------------------------------
  static const MethodChannel _serviceChannel =
      MethodChannel('com.dose_mate/alarm');

  /// Starts the Android foreground service that checks for due doses in background.
  static Future<void> startAlarmService() async {
    if (!Platform.isAndroid) return;
    try {
      await _serviceChannel.invokeMethod('startService');
      debugPrint('NotificationService: foreground service started');
    } catch (e) {
      debugPrint('NotificationService: startService error: $e');
    }
  }

  /// Stops the Android foreground service.
  static Future<void> stopAlarmService() async {
    if (!Platform.isAndroid) return;
    try {
      await _serviceChannel.invokeMethod('stopService');
      debugPrint('NotificationService: foreground service stopped');
    } catch (e) {
      debugPrint('NotificationService: stopService error: $e');
    }
  }

  /// Sends the next alarm timestamp (epoch millis) to the native service.
  static Future<void> updateNextAlarmTime(DateTime? time) async {
    if (!Platform.isAndroid) return;
    try {
      await _serviceChannel.invokeMethod(
        'updateNextAlarmTime',
        time != null ? time.millisecondsSinceEpoch.toDouble() : -1.0,
      );
    } catch (e) {
      debugPrint('NotificationService: updateNextAlarmTime error: $e');
    }
  }

  /// Silences the alarm sound/vibration played by the background service.
  static Future<void> silenceAlarm() async {
    if (!Platform.isAndroid) return;
    try {
      await _serviceChannel.invokeMethod('silenceAlarm');
    } catch (e) {
      debugPrint('NotificationService: silenceAlarm error: $e');
    }
  }

}

@pragma('vm:entry-point')
void _onNotificationTappedBackground(NotificationResponse response) {
  debugPrint('Background alarm tapped: ${response.payload}');
}

