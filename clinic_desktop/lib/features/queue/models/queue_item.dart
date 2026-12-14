// lib/features/queue/models/queue_item.dart
import '../../consultation/models/visit_models.dart';

class QueueItem {
  final int id;
  final int tokenNumber;
  final String patientId;
  final String patientName;
  final String patientMobile;
  final String patientGender;
  final String patientDob;
  final String status;
  final DateTime checkInTime;
  final String? visitId;
  final List<PrescriptionItem> prescriptions;
  final String chiefComplaints;
  final Map<String, dynamic>
      clinicalData; // Added: carries vitals & doctor-tagged procedures

  const QueueItem({
    required this.id,
    required this.tokenNumber,
    required this.patientId,
    required this.patientName,
    required this.patientMobile,
    required this.patientGender,
    required this.patientDob,
    required this.status,
    required this.checkInTime,
    this.visitId,
    this.prescriptions = const [],
    this.chiefComplaints = '',
    this.clinicalData = const {},
  });

  bool get isWaiting => status == 'WAITING';
  bool get isInConsultation => status == 'IN_CONSULTATION';
  bool get isPharmacyPending => status == 'PHARMACY_PENDING';
  bool get isCompleted => status == 'COMPLETED';

  int get age {
    try {
      final birth = DateTime.parse(patientDob);
      final now = DateTime.now();
      int a = now.year - birth.year;
      if (now.month < birth.month ||
          (now.month == birth.month && now.day < birth.day)) {
        a--;
      }
      return a >= 0 ? a : 0;
    } catch (_) {
      return 0;
    }
  }

  factory QueueItem.fromJson(Map<String, dynamic> json) {
    final presList = (json['prescriptions'] as List<dynamic>? ?? []).map((p) {
      final pMap = Map<String, dynamic>.from(p);
      return PrescriptionItem(
        id: pMap['id']?.toString() ?? '',
        medicineId: (pMap['medicineId'] as num?)?.toInt() ?? 0,
        medicineName: pMap['medicineName']?.toString() ?? '',
        dosage: pMap['dosage']?.toString() ?? '',
        frequency: pMap['frequency']?.toString() ?? '',
        durationDays: (pMap['durationDays'] as num?)?.toInt() ?? 0,
        instructions: pMap['instructions']?.toString() ?? '',
      );
    }).toList();

    return QueueItem(
      id: (json['id'] as num).toInt(),
      tokenNumber: (json['tokenNumber'] as num).toInt(),
      patientId: json['patientId']?.toString() ?? '',
      patientName: json['patientName']?.toString() ?? '',
      patientMobile: json['patientMobile']?.toString() ?? '',
      patientGender: json['patientGender']?.toString() ?? 'Male',
      patientDob: json['patientDob']?.toString() ?? '',
      status: json['status']?.toString() ?? 'WAITING',
      checkInTime: DateTime.tryParse(json['checkInTime']?.toString() ?? '') ??
          DateTime.now(),
      visitId: json['visitId']?.toString(),
      prescriptions: presList,
      chiefComplaints: json['chiefComplaints']?.toString() ?? '',
      clinicalData: json['clinicalData'] != null && json['clinicalData'] is Map
          ? Map<String, dynamic>.from(json['clinicalData'] as Map)
          : const {},
    );
  }
}
