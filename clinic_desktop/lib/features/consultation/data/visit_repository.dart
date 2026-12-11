// lib/features/consultation/data/visit_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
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
  final client = ref.watch(apiClientProvider);
  return VisitRepository(client);
});

class VisitRepository {
  final ApiClient _client;

  VisitRepository(this._client);

  Future<List<VisitRecord>> getPatientVisits(String patientId) async {
    final res = await _client.dio.get('/api/patients/$patientId/visits');
    final List<dynamic> data = res.data;

    return data.map((row) {
      final clinicalMap = Map<String, dynamic>.from(row['clinicalData']);
      final prescriptionList = row['prescriptions'] as List<dynamic>;

      return VisitRecord(
        id: row['id'] as String,
        patientId: row['patientId'] as String,
        visitDate: DateTime.parse(row['visitDate'] as String),
        chiefComplaints: row['chiefComplaints'] as String? ?? '',
        clinicalData: ClinicalData(
          bp: clinicalMap['bp'] ?? '',
          pulse: clinicalMap['pulse'] ?? '',
          temperature: clinicalMap['temperature'] ?? '',
          weight: clinicalMap['weight'] ?? '',
          spo2: clinicalMap['spo2'] ?? '',
          customNotes:
              Map<String, String>.from(clinicalMap['customNotes'] ?? {}),
        ),
        prescriptions: prescriptionList.map((p) {
          final pMap = Map<String, dynamic>.from(p);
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

  /// Saves the visit with custom/backdated visitDate & triggers atomic FEFO dispensing in Python
  Future<void> saveVisit({
    required String visitId,
    required String patientId,
    String? visitDate, // <-- ADDED: visitDate parameter
    required String chiefComplaints,
    required ClinicalData clinicalData,
    required List<PrescriptionItem> prescriptions,
  }) async {
    await _client.dio.post(
      '/api/visits',
      data: {
        'visitId': visitId,
        'patientId': patientId,
        'visitDate': visitDate,
        'chiefComplaints': chiefComplaints,
        'clinicalData': clinicalData.toJson(),
        'prescriptions': prescriptions.map((p) => p.toJson()).toList(),
      },
    );
  }
}
