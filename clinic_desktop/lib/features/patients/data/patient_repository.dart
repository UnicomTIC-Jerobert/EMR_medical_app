// lib/features/patients/data/patient_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/patient.dart';
import '../models/medical_profile.dart';

final patientRepositoryProvider = Provider<PatientRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return PatientRepository(client);
});

class PatientRepository {
  final ApiClient _client;

  PatientRepository(this._client);

  Future<List<Patient>> getAllPatients() async {
    final response = await _client.dio.get('/api/patients');
    final List<dynamic> data = response.data;
    return data
        .map((json) => Patient.fromRow(Map<String, dynamic>.from(json)))
        .toList();
  }

  Future<List<Patient>> searchPatients(String query) async {
    if (query.trim().length < 2) return [];
    final response = await _client.dio
        .get('/api/patients/search', queryParameters: {'q': query.trim()});
    final List<dynamic> data = response.data;
    return data
        .map((json) => Patient.fromRow(Map<String, dynamic>.from(json)))
        .toList();
  }

  Future<MedicalProfile> getMedicalProfile(String patientId) async {
    final response =
        await _client.dio.get('/api/patients/$patientId/medical-profile');
    final Map<String, dynamic> data = Map<String, dynamic>.from(response.data);

    final allergies = (data['allergies'] as List<dynamic>)
        .map((a) => AllergyItem.fromMap(Map<String, dynamic>.from(a)))
        .toList();

    return MedicalProfile(
      patientId: data['patientId'],
      bloodGroup: data['bloodGroup'] ?? 'Unknown',
      isPregnant: data['isPregnant'] ?? false,
      allergies: allergies,
      chronicConditions: List<String>.from(data['chronicConditions'] ?? []),
      maintenanceMeds: List<String>.from(data['maintenanceMeds'] ?? []),
      surgeries: List<String>.from(data['surgeries'] ?? []),
      implants: data['implants'] ?? 'None',
      updatedAt: DateTime.parse(data['updatedAt']),
    );
  }

  Future<void> saveMedicalProfile(MedicalProfile profile) async {
    await _client.dio.put(
      '/api/patients/${profile.patientId}/medical-profile',
      data: {
        'blood_group': profile.bloodGroup,
        'is_pregnant': profile.isPregnant,
        'allergies': profile.allergies.map((a) => a.toMap()).toList(),
        'chronic_conditions': profile.chronicConditions,
        'maintenance_meds': profile.maintenanceMeds,
        'surgeries': profile.surgeries,
        'implants': profile.implants,
      },
    );
  }

  Future<Patient> createPatient({
    required String fullName,
    required String mobile,
    required String dob,
    required String gender,
    String? address,
    String? emergencyContact,
    String initialBloodGroup = 'Unknown',
  }) async {
    final response = await _client.dio.post(
      '/api/patients',
      data: {
        'full_name': fullName,
        'mobile': mobile,
        'dob': dob,
        'gender': gender,
        'address': address,
        'emergency_contact': emergencyContact,
        'initial_blood_group': initialBloodGroup,
      },
    );

    return Patient.fromRow(Map<String, dynamic>.from(response.data));
  }
}
