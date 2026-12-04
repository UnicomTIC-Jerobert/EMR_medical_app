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
