import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:dose_mate/features/medication/data/models/medication_model.dart';
import 'package:dose_mate/features/medication/data/models/dose_log_model.dart';
import 'package:dose_mate/features/vitals/data/models/vitals_model.dart';
import 'package:dose_mate/core/models/user_settings_model.dart';

class FirestoreSyncService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  FirestoreSyncService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String? get _userId => _auth.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> get _medicationsRef =>
      _firestore.collection('users').doc(_userId).collection('medications');

  CollectionReference<Map<String, dynamic>> get _doseLogsRef =>
      _firestore.collection('users').doc(_userId).collection('doseLogs');

  CollectionReference<Map<String, dynamic>> get _vitalsRef =>
      _firestore.collection('users').doc(_userId).collection('vitals');

  DocumentReference<Map<String, dynamic>> get _userDocRef =>
      _firestore.collection('users').doc(_userId);

  Future<void> syncMedication(MedicationModel med) async {
    if (_userId == null) return;
    try {
      await _medicationsRef.doc(med.id).set(_medicationToFirestore(med));
    } catch (_) {}
  }

  Future<void> deleteMedication(String medId) async {
    if (_userId == null) return;
    try {
      await _medicationsRef.doc(medId).delete();
      final logs = await _doseLogsRef
          .where('medicationId', isEqualTo: medId)
          .get();
      for (final doc in logs.docs) {
        await doc.reference.delete();
      }
    } catch (_) {}
  }

  Future<List<MedicationModel>> restoreMedications() async {
    if (_userId == null) return [];
    try {
      final snapshot = await _medicationsRef.get();
      return snapshot.docs.map((doc) => _medicationFromFirestore(doc.data())).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> syncDoseLog(DoseLogModel log) async {
    if (_userId == null) return;
    try {
      await _doseLogsRef.doc(log.id).set(_doseLogToFirestore(log));
    } catch (_) {}
  }

  Future<List<DoseLogModel>> restoreDoseLogs() async {
    if (_userId == null) return [];
    try {
      final snapshot = await _doseLogsRef.get();
      return snapshot.docs.map((doc) => _doseLogFromFirestore(doc.data())).toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> syncVital(VitalsModel vital) async {
    if (_userId == null) return;
    try {
      await _vitalsRef.doc(vital.id).set(_vitalToFirestore(vital));
    } catch (_) {}
  }

  Future<void> deleteVital(String vitalId) async {
    if (_userId == null) return;
    try {
      await _vitalsRef.doc(vitalId).delete();
    } catch (_) {}
  }

  Future<List<VitalsModel>> restoreVitals() async {
    if (_userId == null) return [];
    try {
      final snapshot = await _vitalsRef.get();
      return snapshot.docs
          .map((doc) => _vitalFromFirestore(doc.data()))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> syncUserSettings(UserSettingsModel settings) async {
    if (_userId == null) return;
    try {
      await _userDocRef.set({
        'settings': {
          'userName': settings.userName,
          'isElderlyModeEnabled': settings.isElderlyModeEnabled,
          'notificationsEnabled': settings.notificationsEnabled,
          'hasSeenOnboarding': settings.hasSeenOnboarding,
        }
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Saves the user's email and current FCM device token to their Firestore document.
  /// This is called on login/startup so emergency contacts can receive notifications.
  Future<void> updateFcmToken(String token) async {
    if (_userId == null) return;
    try {
      await _userDocRef.set({
        'fcmToken': token,
        'email': _auth.currentUser?.email?.toLowerCase(),
      }, SetOptions(merge: true));
    } catch (_) {}
  }

  /// Given a list of emails (emergency contacts), returns their FCM tokens from Firestore.
  /// This allows the patient's device to notify the caregiver's device.
  Future<List<String>> getFcmTokensForEmails(List<String> emails) async {
    if (emails.isEmpty) return [];
    try {
      final tokens = <String>[];
      // Firestore 'in' query supports max 10 items, chunk accordingly
      for (var i = 0; i < emails.length; i += 10) {
        final chunk = emails.sublist(i, i + 10 > emails.length ? emails.length : i + 10);
        final snapshot = await _firestore
            .collection('users')
            .where('email', whereIn: chunk)
            .get();
        for (final doc in snapshot.docs) {
          final fcmToken = doc.data()['fcmToken'] as String?;
          if (fcmToken != null && fcmToken.isNotEmpty) {
            tokens.add(fcmToken);
          }
        }
      }
      return tokens;
    } catch (_) {
      return [];
    }
  }

  /// Sends a notification to all emergency contacts by writing a Firestore
  /// document to each contact's `incomingNotifications` subcollection.
  /// The contact's device listens to this collection and shows a local notification.
  Future<void> sendNotificationToContacts({
    required List<String> emails,
    required String title,
    required String body,
  }) async {
    if (emails.isEmpty) return;
    try {
      final lowercaseEmails = emails.map((e) => e.toLowerCase()).toList();
      // Find users matching the contact emails
      for (var i = 0; i < lowercaseEmails.length; i += 10) {
        final chunk = lowercaseEmails.sublist(i, i + 10 > lowercaseEmails.length ? lowercaseEmails.length : i + 10);
        final snapshot = await _firestore
            .collection('users')
            .where('email', whereIn: chunk)
            .get();
        for (final doc in snapshot.docs) {
          // Write a notification document into the contact's subcollection
          await doc.reference.collection('incomingNotifications').add({
            'title': title,
            'body': body,
            'sentAt': DateTime.now().toIso8601String(),
            'read': false,
            'senderEmail': _auth.currentUser?.email?.toLowerCase() ?? '',
          });
        }
      }
    } catch (e) {
      // Silent fail – notification delivery is best-effort
    }
  }

  /// Returns a stream of incoming notifications for the current user.
  /// The app listens to this stream and shows local notifications.
  Stream<QuerySnapshot<Map<String, dynamic>>>? incomingNotificationsStream() {
    if (_userId == null) return null;
    return _firestore
        .collection('users')
        .doc(_userId)
        .collection('incomingNotifications')
        .where('read', isEqualTo: false)
        .snapshots();
  }

  /// Marks a notification document as read so it won't fire again.
  Future<void> markNotificationRead(String docId) async {
    if (_userId == null) return;
    try {
      await _firestore
          .collection('users')
          .doc(_userId)
          .collection('incomingNotifications')
          .doc(docId)
          .update({'read': true});
    } catch (_) {}
  }

  Future<UserSettingsModel?> restoreUserSettings() async {
    if (_userId == null) return null;
    try {
      final doc = await _userDocRef.get();
      final data = doc.data()?['settings'] as Map<String, dynamic>?;
      if (data == null) return null;
      return UserSettingsModel(
        userName: data['userName'] as String? ?? 'المستخدم',
        isElderlyModeEnabled: data['isElderlyModeEnabled'] as bool? ?? false,
        notificationsEnabled: data['notificationsEnabled'] as bool? ?? true,
        hasSeenOnboarding: data['hasSeenOnboarding'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _medicationToFirestore(MedicationModel m) {
    return {
      'id': m.id,
      'name': m.name,
      'form': m.form.name,
      'doseAmount': m.doseAmount,
      'doseUnit': m.doseUnit.name,
      'doseTimes': m.doseTimes
          .map((t) => {'hour': t.hour, 'minute': t.minute, 'label': t.label})
          .toList(),
      'startDate': m.startDate.toIso8601String(),
      'endDate': m.endDate?.toIso8601String(),
      'totalStock': m.totalStock,
      'remainingStock': m.remainingStock,
      'notes': m.notes,
      'isActive': m.isActive,
      'createdAt': m.createdAt.toIso8601String(),
      'scheduleType': m.scheduleType.name,
      'daysOfWeek': m.daysOfWeek,
      'intervalDays': m.intervalDays,
      'monthlyDay': m.monthlyDay,
      'colorHex': m.colorHex,
      'imagePath': m.imagePath,
    };
  }

  MedicationModel _medicationFromFirestore(Map<String, dynamic> data) {
    return MedicationModel(
      id: data['id'] as String,
      name: data['name'] as String,
      form: MedicationForm.values.byName(data['form'] as String),
      doseAmount: (data['doseAmount'] as num).toDouble(),
      doseUnit: DoseUnit.values.byName(data['doseUnit'] as String),
      doseTimes: (data['doseTimes'] as List)
          .map((t) => DoseTime(
                hour: (t as Map)['hour'] as int,
                minute: t['minute'] as int,
                label: t['label'] as String,
              ))
          .toList(),
      startDate: DateTime.parse(data['startDate'] as String),
      endDate: data['endDate'] != null ? DateTime.parse(data['endDate'] as String) : null,
      totalStock: data['totalStock'] as int,
      remainingStock: data['remainingStock'] as int,
      notes: data['notes'] as String?,
      isActive: data['isActive'] as bool,
      createdAt: DateTime.parse(data['createdAt'] as String),
      colorHex: data['colorHex'] as String? ?? '#14B8A6',
      imagePath: data['imagePath'] as String?,
      scheduleType: data['scheduleType'] != null
          ? ScheduleType.values.byName(data['scheduleType'] as String)
          : ScheduleType.daily,
      daysOfWeek: data['daysOfWeek'] != null
          ? (data['daysOfWeek'] as List).cast<int>()
          : null,
      intervalDays: data['intervalDays'] as int?,
      monthlyDay: data['monthlyDay'] as int?,
    );
  }

  Map<String, dynamic> _doseLogToFirestore(DoseLogModel log) {
    return {
      'id': log.id,
      'medicationId': log.medicationId,
      'scheduledTime': log.scheduledTime.toIso8601String(),
      'takenAt': log.takenAt?.toIso8601String(),
      'status': log.status.name,
      'note': log.note,
    };
  }

  DoseLogModel _doseLogFromFirestore(Map<String, dynamic> data) {
    return DoseLogModel(
      id: data['id'] as String,
      medicationId: data['medicationId'] as String,
      scheduledTime: DateTime.parse(data['scheduledTime'] as String),
      takenAt: data['takenAt'] != null ? DateTime.parse(data['takenAt'] as String) : null,
      status: DoseStatus.values.byName(data['status'] as String),
      note: data['note'] as String?,
    );
  }

  Map<String, dynamic> _vitalToFirestore(VitalsModel v) {
    return {
      'id': v.id,
      'type': v.type.name,
      'value1': v.value1,
      'value2': v.value2,
      'timestamp': v.timestamp.toIso8601String(),
      'notes': v.notes,
    };
  }

  VitalsModel _vitalFromFirestore(Map<String, dynamic> data) {
    return VitalsModel(
      id: data['id'] as String,
      type: VitalType.values.byName(data['type'] as String),
      value1: (data['value1'] as num).toDouble(),
      value2: data['value2'] != null ? (data['value2'] as num).toDouble() : null,
      timestamp: DateTime.parse(data['timestamp'] as String),
      notes: data['notes'] as String?,
    );
  }
}
