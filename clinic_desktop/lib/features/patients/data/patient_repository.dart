import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../../core/database/database_service.dart';
import '../models/patient.dart';

final patientRepositoryProvider = Provider<PatientRepository>((ref) {
  final dbService = ref.watch(databaseServiceProvider);
  return PatientRepository(dbService);
});

class PatientRepository {
  final DatabaseService _dbService;

  PatientRepository(this._dbService);

  Patient _fromRow(Map<String, dynamic> row) {
    return Patient(
      id: row['id'] as String,
      fullName: row['full_name'] as String,
      mobile: row['mobile'] as String,
      dob: row['dob'] as String,
      gender: row['gender'] as String,
      bloodGroup: row['blood_group'] as String,
      allergies: row['allergies'] as String?,
      address: row['address'] as String?,
      createdAt: DateTime.parse(row['created_at'] as String),
    );
  }

  /// Fetch all patients ordered by most recently registered
  Future<List<Patient>> getAllPatients() async {
    final db = await _dbService.database;
    final List<Map<String, dynamic>> results = await db.query(
      'patients',
      orderBy: 'created_at DESC',
    );
    return results.map(_fromRow).toList();
  }

  /// Multi-attribute index query (Name, Mobile, DOB)
  Future<List<Patient>> searchPatients(String query) async {
    final cleanQ = query.trim().toLowerCase();
    if (cleanQ.length < 2) return [];

    final db = await _dbService.database;
    final List<Map<String, dynamic>> results = await db.rawQuery(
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

    return results.map(_fromRow).toList();
  }

  /// Insert a new patient into SQLite
  Future<Patient> createPatient({
    required String fullName,
    required String mobile,
    required String dob,
    required String gender,
    required String bloodGroup,
    String? allergies,
    String? address,
  }) async {
    final db = await _dbService.database;

    // Generate unique ID based on count
    final countResult =
        await db.rawQuery('SELECT COUNT(*) as count FROM patients');
    final count =
        countResult.isNotEmpty ? (countResult.first['count'] as int? ?? 0) : 0;
    final patientId = 'P-${1000 + count + 1}';
    final now = DateTime.now().toIso8601String();

    await db.insert('patients', {
      'id': patientId,
      'full_name': fullName,
      'mobile': mobile,
      'dob': dob,
      'gender': gender,
      'blood_group': bloodGroup,
      'allergies': allergies?.trim().isEmpty == true ? null : allergies,
      'address': address?.trim().isEmpty == true ? null : address,
      'created_at': now,
    });

    return Patient(
      id: patientId,
      fullName: fullName,
      mobile: mobile,
      dob: dob,
      gender: gender,
      bloodGroup: bloodGroup,
      allergies: allergies?.trim().isEmpty == true ? null : allergies,
      address: address?.trim().isEmpty == true ? null : address,
      createdAt: DateTime.parse(now),
    );
  }
}
