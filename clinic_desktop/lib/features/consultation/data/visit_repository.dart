import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/visit_models.dart';

final visitRepositoryProvider = Provider<VisitRepository>((ref) {
  final dbService = ref.watch(databaseServiceProvider);
  return VisitRepository(dbService);
});

class VisitRepository {
  final DatabaseService _dbService;

  VisitRepository(this._dbService);

  Future<void> saveVisit({
    required String visitId,
    required String patientId,
    required String chiefComplaints,
    required ClinicalData clinicalData,
    required List<PrescriptionItem> prescriptions,
  }) async {
    final db = await _dbService.database;

    await db.transaction((txn) async {
      // 1. Insert visit record with JSON clinical data
      await txn.insert('visits', {
        'id': visitId,
        'patient_id': patientId,
        'visit_date': DateTime.now().toIso8601String(),
        'chief_complaints': chiefComplaints,
        'clinical_data': jsonEncode(clinicalData.toJson()),
        'prescriptions':
            jsonEncode(prescriptions.map((p) => p.toJson()).toList()),
      });

      // 2. Deduct inventory stock for prescribed medicines
      for (var item in prescriptions) {
        if (item.medicineId > 0) {
          final totalDose =
              item.durationDays * 2; // Approximate dose consumption
          await txn.rawUpdate('''
            UPDATE medicines 
            SET stock_qty = MAX(0, stock_qty - ?)
            WHERE id = ?;
          ''', [totalDose, item.medicineId]);
        }
      }
    });
  }
}
