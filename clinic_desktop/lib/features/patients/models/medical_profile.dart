import 'dart:convert';

class AllergyItem {
  final String allergen;
  final String severity; // 'HIGH' | 'MODERATE' | 'MILD'
  final String reaction; // e.g. 'Anaphylaxis', 'Hives'

  const AllergyItem({
    required this.allergen,
    required this.severity,
    required this.reaction,
  });

  Map<String, dynamic> toMap() => {
        'allergen': allergen,
        'severity': severity,
        'reaction': reaction,
      };

  factory AllergyItem.fromMap(Map<String, dynamic> map) => AllergyItem(
        allergen: map['allergen'] as String? ?? '',
        severity: map['severity'] as String? ?? 'MODERATE',
        reaction: map['reaction'] as String? ?? '',
      );
}

class MedicalProfile {
  final String patientId;
  final String bloodGroup;
  final bool isPregnant;
  final List<AllergyItem> allergies;
  final List<String> chronicConditions;
  final List<String> maintenanceMeds;
  final List<String> surgeries;
  final String implants;
  final DateTime updatedAt;

  const MedicalProfile({
    required this.patientId,
    this.bloodGroup = 'Unknown',
    this.isPregnant = false,
    this.allergies = const [],
    this.chronicConditions = const [],
    this.maintenanceMeds = const [],
    this.surgeries = const [],
    this.implants = 'None',
    required this.updatedAt,
  });

  bool get hasSevereAllergies => allergies.any((a) => a.severity == 'HIGH');

  factory MedicalProfile.fromRow(Map<String, dynamic> row) {
    final allergyList =
        (jsonDecode(row['allergies_json'] as String) as List<dynamic>)
            .map((a) => AllergyItem.fromMap(a as Map<String, dynamic>))
            .toList();

    return MedicalProfile(
      patientId: row['patient_id'] as String,
      bloodGroup: row['blood_group'] as String? ?? 'Unknown',
      isPregnant: (row['is_pregnant'] as int? ?? 0) == 1,
      allergies: allergyList,
      chronicConditions: List<String>.from(
          jsonDecode(row['chronic_conditions_json'] as String)),
      maintenanceMeds:
          List<String>.from(jsonDecode(row['maintenance_meds_json'] as String)),
      surgeries: List<String>.from(jsonDecode(row['surgeries_json'] as String)),
      implants: row['implants'] as String? ?? 'None',
      updatedAt: DateTime.parse(row['updated_at'] as String),
    );
  }
}
