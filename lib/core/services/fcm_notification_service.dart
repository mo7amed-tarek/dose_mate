import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import '../services/firestore_sync_service.dart';
import '../services/user_settings_reader.dart';

/// Handles Firebase Cloud Messaging initialization, token management,
/// and sending push notifications to emergency contacts.
class FcmNotificationService {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirestoreSyncService _firestoreSync;

  FcmNotificationService(this._firestoreSync);

  /// Call this once at app startup after Firebase is initialized.
  Future<void> init() async {
    // Request push notification permissions
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Get device FCM token and save it to Firestore
    try {
      final token = await _messaging.getToken();
      if (token != null) {
        debugPrint('FcmNotificationService: FCM Token = $token');
        await _firestoreSync.updateFcmToken(token);
      }
    } catch (e) {
      debugPrint('FcmNotificationService: Failed to get FCM token: $e');
    }

    // Refresh token when it changes (e.g. after re-install or token rotation)
    _messaging.onTokenRefresh.listen((newToken) async {
      debugPrint('FcmNotificationService: FCM token refreshed = $newToken');
      await _firestoreSync.updateFcmToken(newToken);
    });
  }

  /// Sends a push notification to all emergency contacts who have the app installed.
  ///
  /// [medicationName] - the name of the medication
  /// [actionType]     - 'snoozed', 'skipped', or 'missed'
  /// [time]           - the scheduled time of the dose
  Future<void> notifyEmergencyContacts({
    required String medicationName,
    required String actionType,
    DateTime? time,
  }) async {

    final contacts = UserSettingsReader.enabledEmergencyContacts;
    final emails = contacts
        .where((c) => c.email != null && c.email!.isNotEmpty)
        .map((c) => c.email!)
        .toList();

    if (emails.isEmpty) {
      debugPrint('FcmNotificationService: No emergency contacts with email found.');
      return;
    }

    // Build notification content
    final formattedTime = time != null
        ? '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}'
        : '';

    String title = '⚠️ تنبيه - DoseMate';
    String body = '';
    if (actionType == 'snoozed') {
      body = 'قام المريض بتأجيل جرعة دواء $medicationName المقررة في $formattedTime لمدة 10 دقائق.';
    } else if (actionType == 'skipped') {
      body = 'قام المريض بتخطي جرعة دواء $medicationName المقررة في $formattedTime.';
    } else if (actionType == 'missed') {
      title = '🚨 تنبيه عاجل - DoseMate';
      body = 'لم يقم المريض بأخذ جرعة دواء $medicationName المقررة في $formattedTime (تجاوز 30 دقيقة).';
    }

    if (body.isEmpty) return;

    // Send notifications via Firestore (contact's device listens and shows local notification)
    await _firestoreSync.sendNotificationToContacts(
      emails: emails,
      title: title,
      body: body,
    );
    debugPrint('FcmNotificationService: Notification sent to ${emails.length} contact(s) via Firestore.');
  }
}
