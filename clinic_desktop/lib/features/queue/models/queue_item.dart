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
  final String
      status; // 'WAITING', 'IN_CONSULTATION', 'PHARMACY_PENDING', 'COMPLETED'
  final DateTime checkInTime;
  final String? visitId;
  final List<PrescriptionItem> prescriptions;
  final String chiefComplaints;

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
        id: pMap['id'] ?? '',
        medicineId: pMap['medicineId'] ?? 0,
        medicineName: pMap['medicineName'] ?? '',
        dosage: pMap['dosage'] ?? '',
        frequency: pMap['frequency'] ?? '',
        durationDays: pMap['durationDays'] ?? 0,
        instructions: pMap['instructions'] ?? '',
      );
    }).toList();

    return QueueItem(
      id: json['id'] as int,
      tokenNumber: json['tokenNumber'] as int,
      patientId: json['patientId'] as String,
      patientName: json['patientName'] as String,
      patientMobile: json['patientMobile'] as String,
      patientGender: json['patientGender'] as String,
      patientDob: json['patientDob'] as String,
      status: json['status'] as String,
      checkInTime: DateTime.parse(json['checkInTime'] as String),
      visitId: json['visitId'] as String?,
      prescriptions: presList,
      chiefComplaints: json['chiefComplaints'] as String? ?? '',
    );
  }
}
