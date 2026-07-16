import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:dose_mate/core/di/hive_boxes.dart';
import 'package:dose_mate/core/models/user_settings_model.dart';
import 'package:dose_mate/core/utils/error_messages.dart';
import 'emergency_contact_state.dart';

class EmergencyContactCubit extends Cubit<EmergencyContactState> {
  EmergencyContactCubit() : super(EmergencyContactInitial());

  Box<EmergencyContact> get _box => HiveBoxes.emergencyContacts.get<EmergencyContact>();

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  CollectionReference<Map<String, dynamic>>? get _firestoreCollection {
    final uid = _uid;
    if (uid == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('emergency_contacts');
  }

  Map<String, dynamic> _contactToMap(EmergencyContact c) => {
        'name': c.name,
        'phone': c.phone,
        'relation': c.relation,
        'isEnabled': c.isEnabled,
      };

  EmergencyContact _contactFromMap(Map<String, dynamic> map) => EmergencyContact(
        name: map['name'] ?? '',
        phone: map['phone'] ?? '',
        relation: map['relation'] ?? '',
        isEnabled: map['isEnabled'] ?? true,
      );

  dynamic _findLocalKey(EmergencyContact contact) {
    for (final key in _box.keys) {
      final stored = _box.get(key);
      if (stored != null &&
          stored.name == contact.name &&
          stored.phone == contact.phone) {
        return key;
      }
    }
    return null;
  }

  void _migrateFromSettingsIfNeeded() {
    if (_box.isNotEmpty) return;
    try {
      final settingsBox = Hive.box<UserSettingsModel>(HiveBoxes.userSettings.name);
      final settings = settingsBox.get('settings');
      if (settings == null || settings.emergencyContacts.isEmpty) return;

      for (final contact in settings.emergencyContacts) {
        _box.add(contact);
      }
    } catch (_) {}
  }

  void loadContacts() {
    emit(EmergencyContactLoading());
    try {
      _migrateFromSettingsIfNeeded();
      final contacts = _box.values.toList();
      emit(EmergencyContactLoaded(contacts));
    } catch (e) {
      emit(EmergencyContactError('فشل تحميل جهات الاتصال: ${AppErrorMessages.fromException(e)}'));
    }

    // Also fetch from Firestore (if logged in) and merge
    final collection = _firestoreCollection;
    if (collection != null) {
      collection.get().then((snapshot) {
        if (snapshot.docs.isEmpty) {
          // Push local contacts to Firestore
          _syncLocalToFirestore();
        } else {
          // Use Firestore as source of truth
          final contacts = snapshot.docs
              .map((doc) => _contactFromMap(doc.data()))
              .toList();
          // Update local Hive cache
          _box.clear();
          for (final c in contacts) {
            _box.add(c);
          }
          if (!isClosed) emit(EmergencyContactLoaded(contacts));
        }
      }).catchError((_) {
        // Firestore failed, keep using local data
      });
    }
  }

  Future<void> _syncLocalToFirestore() async {
    final collection = _firestoreCollection;
    if (collection == null) return;
    for (final contact in _box.values) {
      await collection.add(_contactToMap(contact));
    }
  }

  Future<void> addContact(EmergencyContact contact) async {
    try {
      await _box.add(contact);
      // Sync to Firestore
      await _firestoreCollection?.add(_contactToMap(contact));
      loadContacts();
    } catch (e) {
      emit(EmergencyContactError('فشل إضافة جهة الاتصال: ${AppErrorMessages.fromException(e)}'));
    }
  }

  Future<void> replaceContact(EmergencyContact oldContact, EmergencyContact newContact) async {
    try {
      // Update Hive
      final key = _findLocalKey(oldContact);
      if (key != null) {
        await _box.put(key, newContact);
      }
      // Update Firestore
      final collection = _firestoreCollection;
      if (collection != null) {
        final snapshot = await collection
            .where('name', isEqualTo: oldContact.name)
            .where('phone', isEqualTo: oldContact.phone)
            .get();
        for (final doc in snapshot.docs) {
          await doc.reference.update(_contactToMap(newContact));
        }
      }
      loadContacts();
    } catch (e) {
      emit(EmergencyContactError('فشل تحديث جهة الاتصال: ${AppErrorMessages.fromException(e)}'));
    }
  }

  Future<void> updateContact(EmergencyContact contact) async {
    try {
      final key = _findLocalKey(contact);
      if (key != null) {
        await _box.put(key, contact);
      }
      loadContacts();
    } catch (e) {
      emit(EmergencyContactError('فشل تحديث جهة الاتصال: ${AppErrorMessages.fromException(e)}'));
    }
  }

  Future<void> toggleContactEnabled(EmergencyContact contact, bool isEnabled) async {
    await replaceContact(contact, contact.copyWith(isEnabled: isEnabled));
  }

  Future<void> deleteContact(EmergencyContact contact) async {
    try {
      // Delete from Hive
      final key = _findLocalKey(contact);
      if (key != null) {
        await _box.delete(key);
      }
      // Delete from Firestore
      final collection = _firestoreCollection;
      if (collection != null) {
        final snapshot = await collection
            .where('name', isEqualTo: contact.name)
            .where('phone', isEqualTo: contact.phone)
            .get();
        for (final doc in snapshot.docs) {
          await doc.reference.delete();
        }
      }
      loadContacts();
    } catch (e) {
      emit(EmergencyContactError('فشل حذف جهة الاتصال: ${AppErrorMessages.fromException(e)}'));
    }
  }
}
