// lib/features/patients/models/patient.dart

class Patient {
  final String id;
  final String fullName;
  final String mobile;
  final String dob; // YYYY-MM-DD
  final String gender;
  final String? address;
  final String? emergencyContact;
  final DateTime createdAt;

  const Patient({
    required this.id,
    required this.fullName,
    required this.mobile,
    required this.dob,
    required this.gender,
    this.address,
    this.emergencyContact,
    required this.createdAt,
  });

  /// Automatically calculates patient age from DOB
  int get age {
    try {
      final birth = DateTime.parse(dob);
      final today = DateTime.now();
      int a = today.year - birth.year;
      if (today.month < birth.month ||
          (today.month == birth.month && today.day < birth.day)) {
        a--;
      }
      return a >= 0 ? a : 0;
    } catch (_) {
      return 0;
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'full_name': fullName,
        'mobile': mobile,
        'dob': dob,
        'gender': gender,
        'address': address,
        'emergency_contact': emergencyContact,
        'created_at': createdAt.toIso8601String(),
      };

  factory Patient.fromRow(Map<String, dynamic> row) => Patient(
        id: row['id'] as String,
        fullName: row['full_name'] as String,
        mobile: row['mobile'] as String,
        dob: row['dob'] as String,
        gender: row['gender'] as String,
        address: row['address'] as String?,
        emergencyContact: row['emergency_contact'] as String?,
        createdAt: DateTime.parse(row['created_at'] as String),
      );
}
