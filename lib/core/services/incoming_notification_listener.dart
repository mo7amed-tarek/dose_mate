import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'firestore_sync_service.dart';
import 'notification_service.dart';

/// Listens to the current user's `incomingNotifications` Firestore subcollection
/// and shows a local push notification whenever a new unread document arrives.
///
/// This enables caregiver-to-patient (and patient-to-caregiver) notification
/// delivery without requiring a Cloud Function — the sender writes to Firestore
/// and the receiver's device shows a local notification.
class IncomingNotificationListener {
  final FirestoreSyncService _firestoreSync;
  StreamSubscription? _subscription;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'incoming_care_channel',
    'إشعارات الرعاية',
    description: 'إشعارات من المريض إلى مقدم الرعاية',
    importance: Importance.max,
    playSound: true,
    enableVibration: true,
  );

  IncomingNotificationListener(this._firestoreSync);

  /// Call this once after login to start listening for incoming notifications.
  Future<void> startListening() async {
    // Ensure the notification channel is created
    await NotificationService.notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(_channel);

    final stream = _firestoreSync.incomingNotificationsStream();
    if (stream == null) {
      debugPrint('IncomingNotificationListener: No user logged in, skipping.');
      return;
    }

    _subscription?.cancel();
    _subscription = stream.listen((snapshot) async {
      for (final doc in snapshot.docChanges) {
        // Only react to newly added documents
        if (doc.type.name != 'added') continue;

        final data = doc.doc.data();
        if (data == null) continue;

        final title = data['title'] as String? ?? 'DoseMate';
        final body = data['body'] as String? ?? '';
        final docId = doc.doc.id;

        debugPrint(
            'IncomingNotificationListener: Showing notification "$title"');

        // Show local notification
        await NotificationService.notificationsPlugin.show(
          docId.hashCode,
          title,
          body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              _channel.id,
              _channel.name,
              channelDescription: _channel.description,
              importance: Importance.max,
              priority: Priority.high,
              icon: '@mipmap/ic_launcher',
            ),
          ),
        );

        // Mark as read to prevent showing it again
        await _firestoreSync.markNotificationRead(docId);
      }
    }, onError: (e) {
      debugPrint('IncomingNotificationListener: Stream error: $e');
    });

    debugPrint('IncomingNotificationListener: Listening for incoming notifications.');
  }

  /// Call this on logout or app disposal.
  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
    debugPrint('IncomingNotificationListener: Stopped listening.');
  }
}
