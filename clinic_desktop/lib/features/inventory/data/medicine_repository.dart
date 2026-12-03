import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../../core/database/database_service.dart';
import '../models/medicine.dart';

final medicineRepositoryProvider =
    ChangeNotifierProvider<MedicineRepository>((ref) {
  final dbService = ref.watch(databaseServiceProvider);
  final repo = MedicineRepository(dbService);
  repo.loadFromDatabase(); // Initial load
  return repo;
});

class MedicineRepository extends ChangeNotifier {
  final DatabaseService _dbService;
  List<Medicine> _medicines = [];
  List<String> _masterSymptoms = [];
  bool _isLoading = true;

  MedicineRepository(this._dbService);

  List<Medicine> get medicines => List.unmodifiable(_medicines);
  List<String> get masterSymptoms => List.unmodifiable(_masterSymptoms);
  bool get isLoading => _isLoading;

  /// Load medicines and master symptoms from SQLite
  Future<void> loadFromDatabase() async {
    _isLoading = true;
    notifyListeners();

    final db = await _dbService.database;

    // 1. Fetch medicines
    final List<Map<String, dynamic>> medRows =
        await db.query('medicines', orderBy: 'id DESC');
    _medicines = medRows.map((row) {
      final symptomsList =
          List<String>.from(jsonDecode(row['symptoms_json'] as String));
      return Medicine(
        id: row['id'] as int,
        brandName: row['brand_name'] as String,
        genericName: row['generic_name'] as String,
        category: row['category'] as String,
        stockQty: row['stock_qty'] as int,
        unitPrice: (row['unit_price'] as num).toDouble(),
        symptoms: symptomsList,
      );
    }).toList();

    // 2. Fetch master symptoms catalog
    final List<Map<String, dynamic>> symptomRows =
        await db.query('master_symptoms', orderBy: 'name ASC');
    _masterSymptoms = symptomRows.map((r) => r['name'] as String).toList();

    _isLoading = false;
    notifyListeners();
  }

  /// Semantic Search (simulated vector match across Brand, Generic, and Symptoms)
  Future<List<Medicine>> semanticSearch(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return [];

    return _medicines.where((m) {
      final brandMatch = m.brandName.toLowerCase().contains(q);
      final genericMatch = m.genericName.toLowerCase().contains(q);
      final symptomMatch = m.symptoms.any(
          (s) => s.toLowerCase().contains(q) || q.contains(s.toLowerCase()));
      return brandMatch || genericMatch || symptomMatch;
    }).toList();
  }

  /// Persistent stock deduction in SQLite
  Future<void> deductStock(int medicineId, int quantity) async {
    final db = await _dbService.database;
    await db.rawUpdate('''
      UPDATE medicines 
      SET stock_qty = MAX(0, stock_qty - ?)
      WHERE id = ?;
    ''', [quantity, medicineId]);

    // Update in-memory cache
    final med = _medicines.firstWhere((m) => m.id == medicineId,
        orElse: () => throw Exception('Not found'));
    med.stockQty = (med.stockQty - quantity).clamp(0, 999999);
    notifyListeners();
  }

  /// Persistent stock replenishment in SQLite
  Future<void> addStock(int medicineId, int delta) async {
    final db = await _dbService.database;
    await db.rawUpdate('''
      UPDATE medicines 
      SET stock_qty = stock_qty + ?
      WHERE id = ?;
    ''', [delta, medicineId]);

    // Update in-memory cache
    final med = _medicines.firstWhere((m) => m.id == medicineId);
    med.stockQty += delta;
    notifyListeners();
  }

  /// Insert new medicine and register any new symptoms into master catalog
  Future<void> createMedicine({
    required String brandName,
    required String genericName,
    required String category,
    required int stockQty,
    required double unitPrice,
    required List<String> symptoms,
  }) async {
    final db = await _dbService.database;

    // 1. Insert medicine record
    final id = await db.insert('medicines', {
      'brand_name': brandName,
      'generic_name': genericName,
      'category': category,
      'stock_qty': stockQty,
      'unit_price': unitPrice,
      'symptoms_json': jsonEncode(symptoms),
    });

    // 2. Ensure all symptom tags are registered in master_symptoms (ignoring duplicates)
    for (var s in symptoms) {
      await db.insert(
        'master_symptoms',
        {'name': s.toLowerCase().trim()},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }

    // Refresh memory cache
    await loadFromDatabase();
  }
}
