import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_service.dart';
import '../models/visit_models.dart';

class VisitRecord {
  final String id;
  final String patientId;
  final DateTime visitDate;
  final String chiefComplaints;
  final ClinicalData clinicalData;
  final List<PrescriptionItem> prescriptions;

  VisitRecord({
    required this.id,
    required this.patientId,
    required this.visitDate,
    required this.chiefComplaints,
    required this.clinicalData,
    required this.prescriptions,
  });
}

final visitRepositoryProvider = Provider<VisitRepository>((ref) {
  final dbService = ref.watch(databaseServiceProvider);
  return VisitRepository(dbService);
});

class VisitRepository {
  final DatabaseService _dbService;

  VisitRepository(this._dbService);

  /// Fetch all historical visits for a specific patient
  Future<List<VisitRecord>> getPatientVisits(String patientId) async {
    final db = await _dbService.database;
    final List<Map<String, dynamic>> rows = await db.query(
      'visits',
      where: 'patient_id = ?',
      whereArgs: [patientId],
      orderBy: 'visit_date DESC',
    );

    return rows.map((row) {
      final clinicalMap = jsonDecode(row['clinical_data'] as String) as Map<String, dynamic>;
      final prescriptionList = jsonDecode(row['prescriptions'] as String) as List<dynamic>;

      return VisitRecord(
        id: row['id'] as String,
        patientId: row['patient_id'] as String,
        visitDate: DateTime.parse(row['visit_date'] as String),
        chiefComplaints: row['chief_complaints'] as String? ?? '',
        clinicalData: ClinicalData(
          bp: clinicalMap['bp'] ?? '',
          pulse: clinicalMap['pulse'] ?? '',
          temperature: clinicalMap['temperature'] ?? '',
          weight: clinicalMap['weight'] ?? '',
          spo2: clinicalMap['spo2'] ?? '',
          customNotes: Map<String, String>.from(clinicalMap['customNotes'] ?? {}),
        ),
        prescriptions: prescriptionList.map((p) {
          final pMap = p as Map<String, dynamic>;
          return PrescriptionItem(
            id: pMap['id'] ?? '',
            medicineId: pMap['medicineId'] ?? 0,
            medicineName: pMap['medicineName'] ?? '',
            dosage: pMap['dosage'] ?? '',
            frequency: pMap['frequency'] ?? '',
            durationDays: pMap['durationDays'] ?? 0,
            instructions: pMap['instructions'] ?? '',
          );
        }).toList(),
      );
    }).toList();
  }

  Future<void> saveVisit({
    required String visitId,
    required String patientId,
    required String chiefComplaints,
    required ClinicalData clinicalData,
    required List<PrescriptionItem> prescriptions,
  }) async {
    final db = await _dbService.database;

    await db.transaction((txn) async {
      await txn.insert('visits', {
        'id': visitId,
        'patient_id': patientId,
        'visit_date': DateTime.now().toIso8601String(),
        'chief_complaints': chiefComplaints,
        'clinical_data': jsonEncode(clinicalData.toJson()),
        'prescriptions': jsonEncode(prescriptions.map((p) => p.toJson()).toList()),
      });

      for (var item in prescriptions) {
        if (item.medicineId > 0) {
          final totalDose = item.durationDays * 2;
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