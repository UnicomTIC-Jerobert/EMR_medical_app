// lib/features/patients/data/patient_repository.dart
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../../core/database/database_service.dart';
import '../models/patient.dart';
import '../models/medical_profile.dart';

final patientRepositoryProvider = Provider<PatientRepository>((ref) {
  final dbService = ref.watch(databaseServiceProvider);
  return PatientRepository(dbService);
});

class PatientRepository {
  final DatabaseService _dbService;

  PatientRepository(this._dbService);

  Future<List<Patient>> getAllPatients() async {
    final db = await _dbService.database;
    final results = await db.query('patients', orderBy: 'created_at DESC');
    return results.map(Patient.fromRow).toList();
  }

  Future<List<Patient>> searchPatients(String query) async {
    final cleanQ = query.trim().toLowerCase();
    if (cleanQ.length < 2) return [];

    final db = await _dbService.database;
    final results = await db.rawQuery(
      '''
      SELECT * FROM patients
      WHERE lower(full_name) LIKE ? 
         OR mobile LIKE ? 
         OR dob LIKE ?
      ORDER BY created_at DESC
      LIMIT 10;
      ''',
      ['%$cleanQ%', '%$cleanQ%', '%$cleanQ%'],
    );
    return results.map(Patient.fromRow).toList();
  }

  /// Fetch the decoupled clinical profile for a patient
  Future<MedicalProfile> getMedicalProfile(String patientId) async {
    final db = await _dbService.database;
    final rows = await db.query(
      'patient_medical_profiles',
      where: 'patient_id = ?',
      whereArgs: [patientId],
    );

    if (rows.isEmpty) {
      return MedicalProfile(
        patientId: patientId,
        updatedAt: DateTime.now(),
      );
    }

    return MedicalProfile.fromRow(rows.first);
  }

  /// Save or update a patient's clinical medical profile
  Future<void> saveMedicalProfile(MedicalProfile profile) async {
    final db = await _dbService.database;
    final now = DateTime.now().toIso8601String();

    await db.insert(
      'patient_medical_profiles',
      {
        'patient_id': profile.patientId,
        'blood_group': profile.bloodGroup,
        'is_pregnant': profile.isPregnant ? 1 : 0,
        'allergies_json':
            jsonEncode(profile.allergies.map((a) => a.toMap()).toList()),
        'chronic_conditions_json': jsonEncode(profile.chronicConditions),
        'maintenance_meds_json': jsonEncode(profile.maintenanceMeds),
        'surgeries_json': jsonEncode(profile.surgeries),
        'implants': profile.implants,
        'updated_at': now,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Register patient and create an initial blank medical profile
  Future<Patient> createPatient({
    required String fullName,
    required String mobile,
    required String dob,
    required String gender,
    String? address,
    String? emergencyContact,
    String initialBloodGroup = 'Unknown',
  }) async {
    final db = await _dbService.database;
    final countResult =
        await db.rawQuery('SELECT COUNT(*) as count FROM patients');
    final count =
        countResult.isNotEmpty ? (countResult.first['count'] as int? ?? 0) : 0;
    final patientId = 'P-${1000 + count + 1}';
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      // 1. Insert pure administrative record
      await txn.insert('patients', {
        'id': patientId,
        'full_name': fullName,
        'mobile': mobile,
        'dob': dob,
        'gender': gender,
        'address': address,
        'emergency_contact': emergencyContact,
        'created_at': now,
      });

      // 2. Initialize clinical profile record
      await txn.insert('patient_medical_profiles', {
        'patient_id': patientId,
        'blood_group': initialBloodGroup,
        'is_pregnant': 0,
        'allergies_json': jsonEncode([]),
        'chronic_conditions_json': jsonEncode([]),
        'maintenance_meds_json': jsonEncode([]),
        'surgeries_json': jsonEncode([]),
        'implants': 'None',
        'updated_at': now,
      });
    });

    return Patient(
      id: patientId,
      fullName: fullName,
      mobile: mobile,
      dob: dob,
      gender: gender,
      address: address,
      emergencyContact: emergencyContact,
      createdAt: DateTime.parse(now),
    );
  }
}
