// lib/features/settings/models/clinic_settings.dart

class ClinicSettings {
  final String clinicName;
  final String clinicAddress;
  final String clinicPhone;
  final String clinicTagline;
  final String doctorName;
  final String doctorQualifications;
  final String doctorSpecialty;
  final String doctorRegNumber;

  ClinicSettings({
    required this.clinicName,
    required this.clinicAddress,
    required this.clinicPhone,
    required this.clinicTagline,
    required this.doctorName,
    required this.doctorQualifications,
    required this.doctorSpecialty,
    required this.doctorRegNumber,
  });

  factory ClinicSettings.fromJson(Map<String, dynamic> json) {
    return ClinicSettings(
      clinicName:
          json['clinic_name'] as String? ?? 'OmniClinic Medical Workstation',
      clinicAddress:
          json['clinic_address'] as String? ?? '124 Healthcare Boulevard',
      clinicPhone: json['clinic_phone'] as String? ?? '+94 11 234 5678',
      clinicTagline: json['clinic_tagline'] as String? ??
          'Outpatient Medical Consultation File',
      doctorName:
          json['doctor_name'] as String? ?? 'Dr. Arthur Vance, MBBS, MD',
      doctorQualifications:
          json['doctor_qualifications'] as String? ?? 'MBBS, MD',
      doctorSpecialty:
          json['doctor_specialty'] as String? ?? 'Consultant Physician',
      doctorRegNumber: json['doctor_reg_number'] as String? ?? 'SLMC #948201',
    );
  }

  Map<String, dynamic> toJson() => {
        'clinic_name': clinicName,
        'clinic_address': clinicAddress,
        'clinic_phone': clinicPhone,
        'clinic_tagline': clinicTagline,
        'doctor_name': doctorName,
        'doctor_qualifications': doctorQualifications,
        'doctor_specialty': doctorSpecialty,
        'doctor_reg_number': doctorRegNumber,
      };
}
