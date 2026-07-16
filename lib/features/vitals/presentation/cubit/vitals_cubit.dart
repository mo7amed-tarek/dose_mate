import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:hive/hive.dart';
import 'package:dose_mate/core/di/hive_boxes.dart';
import 'package:dose_mate/core/services/firestore_sync_service.dart';
import 'package:dose_mate/core/utils/error_messages.dart';
import 'package:dose_mate/features/vitals/data/models/vitals_model.dart';
import 'vitals_state.dart';

class VitalsCubit extends Cubit<VitalsState> {
  final FirestoreSyncService _firestoreSync;

  VitalsCubit(this._firestoreSync) : super(VitalsInitial());

  Box<VitalsModel> get _box => HiveBoxes.vitalsLogs.get<VitalsModel>();

  void loadVitals() {
    emit(VitalsLoading());
    try {
      final vitals = _box.values.toList();
      vitals.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      emit(VitalsLoaded(vitals));
    } catch (e) {
      emit(VitalsError('فشل تحميل المؤشرات الحيوية: ${AppErrorMessages.fromException(e)}'));
    }
  }

  Future<void> addVital(VitalsModel vital) async {
    try {
      await _box.put(vital.id, vital);
      await _firestoreSync.syncVital(vital);
      loadVitals();
    } catch (e) {
      emit(VitalsError('فشل إضافة القياس: ${AppErrorMessages.fromException(e)}'));
    }
  }

  Future<void> deleteVital(String id) async {
    try {
      await _box.delete(id);
      await _firestoreSync.deleteVital(id);
      loadVitals();
    } catch (e) {
      emit(VitalsError('فشل حذف القياس: ${AppErrorMessages.fromException(e)}'));
    }
  }

  Future<void> restoreFromFirestore() async {
    try {
      final vitals = await _firestoreSync.restoreVitals();
      for (final vital in vitals) {
        await _box.put(vital.id, vital);
      }
      loadVitals();
    } catch (_) {}
  }
}
