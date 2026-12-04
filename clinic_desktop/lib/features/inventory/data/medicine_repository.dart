import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import '../../../core/database/database_service.dart';
import '../models/medicine.dart';
import '../models/medicine_batch.dart';

final medicineRepositoryProvider =
    ChangeNotifierProvider<MedicineRepository>((ref) {
  final dbService = ref.watch(databaseServiceProvider);
  final repo = MedicineRepository(dbService);
  repo.loadFromDatabase();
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

  /// Loads medicines with computed inventory metrics from live batches
  Future<void> loadFromDatabase() async {
    _isLoading = true;
    notifyListeners();

    final db = await _dbService.database;

    // 1. Query medicines aggregated with batch inventory
    final List<Map<String, dynamic>> medRows = await db.rawQuery('''
      SELECT 
        m.id, 
        m.brand_name, 
        m.generic_name, 
        m.category, 
        m.symptoms_json,
        COALESCE(SUM(b.quantity_remaining), 0) AS total_stock,
        (
          SELECT b2.selling_price 
          FROM medicine_batches b2 
          WHERE b2.medicine_id = m.id AND b2.quantity_remaining > 0
          ORDER BY b2.expiry_date ASC, b2.id ASC 
          LIMIT 1
        ) AS active_selling_price,
        (
          SELECT b3.expiry_date 
          FROM medicine_batches b3 
          WHERE b3.medicine_id = m.id AND b3.quantity_remaining > 0
          ORDER BY b3.expiry_date ASC, b3.id ASC 
          LIMIT 1
        ) AS earliest_expiry
      FROM medicines m
      LEFT JOIN medicine_batches b ON m.id = b.medicine_id AND b.quantity_remaining > 0
      GROUP BY m.id
      ORDER BY m.id DESC;
    ''');

    _medicines = medRows.map((row) {
      final symptomsList =
          List<String>.from(jsonDecode(row['symptoms_json'] as String));
      return Medicine(
        id: row['id'] as int,
        brandName: row['brand_name'] as String,
        genericName: row['generic_name'] as String,
        category: row['category'] as String,
        symptoms: symptomsList,
        totalStock: (row['total_stock'] as num?)?.toInt() ?? 0,
        activeSellingPrice:
            (row['active_selling_price'] as num?)?.toDouble() ?? 0.0,
        earliestExpiry: row['earliest_expiry'] as String?,
      );
    }).toList();

    // 2. Fetch master symptoms catalog
    final List<Map<String, dynamic>> symptomRows =
        await db.query('master_symptoms', orderBy: 'name ASC');
    _masterSymptoms = symptomRows.map((r) => r['name'] as String).toList();

    _isLoading = false;
    notifyListeners();
  }

  /// Semantic search matching Brand, Generic, or Symptoms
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

  /// Fetch all historical batches for a specific medicine (Audit view)
  Future<List<MedicineBatch>> getBatchesForMedicine(int medicineId) async {
    final db = await _dbService.database;
    final List<Map<String, dynamic>> rows = await db.query(
      'medicine_batches',
      where: 'medicine_id = ?',
      whereArgs: [medicineId],
      orderBy: 'received_date DESC, id DESC',
    );
    return rows.map(MedicineBatch.fromRow).toList();
  }

  /// Receive New Inward Batch with audit transaction
  Future<void> receiveNewBatch({
    required int medicineId,
    required String batchNumber,
    required int quantity,
    required double costPrice,
    required double sellingPrice,
    required String expiryDate,
  }) async {
    final db = await _dbService.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      // 1. Insert into medicine_batches
      final batchId = await txn.insert('medicine_batches', {
        'medicine_id': medicineId,
        'batch_number': batchNumber.trim().toUpperCase(),
        'quantity_received': quantity,
        'quantity_remaining': quantity,
        'cost_price': costPrice,
        'selling_price': sellingPrice,
        'expiry_date': expiryDate,
        'received_date': now,
      });

      // 2. Record immutable audit transaction
      await txn.insert('stock_transactions', {
        'medicine_id': medicineId,
        'batch_id': batchId,
        'transaction_type': 'INWARD',
        'quantity': quantity,
        'unit_price': costPrice,
        'reference_id': 'BATCH_RECEIVE',
        'timestamp': now,
      });
    });

    await loadFromDatabase();
  }

  /// FEFO (First Expiry, First Out) Dispensing:
  /// Automatically dispenses from the earliest expiring batch first.
  Future<void> deductStockFEFO({
    required int medicineId,
    required int quantityToDeduct,
    required String visitId,
  }) async {
    final db = await _dbService.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      // 1. Fetch active batches sorted by Expiry Date ASC (FEFO)
      final List<Map<String, dynamic>> activeBatches = await txn.rawQuery('''
        SELECT * FROM medicine_batches 
        WHERE medicine_id = ? AND quantity_remaining > 0
        ORDER BY expiry_date ASC, id ASC;
      ''', [medicineId]);

      int remainingDeduction = quantityToDeduct;

      for (var batchRow in activeBatches) {
        if (remainingDeduction <= 0) break;

        final batchId = batchRow['id'] as int;
        final currentRemaining = batchRow['quantity_remaining'] as int;
        final sellingPrice = (batchRow['selling_price'] as num).toDouble();

        if (currentRemaining >= remainingDeduction) {
          // This batch can fulfill the rest of the requirement
          await txn.rawUpdate('''
            UPDATE medicine_batches 
            SET quantity_remaining = quantity_remaining - ? 
            WHERE id = ?;
          ''', [remainingDeduction, batchId]);

          await txn.insert('stock_transactions', {
            'medicine_id': medicineId,
            'batch_id': batchId,
            'transaction_type': 'DISPENSED',
            'quantity': -remainingDeduction,
            'unit_price': sellingPrice,
            'reference_id': visitId,
            'timestamp': now,
          });

          remainingDeduction = 0;
        } else {
          // Deplete this batch and move to next
          await txn.rawUpdate('''
            UPDATE medicine_batches 
            SET quantity_remaining = 0 
            WHERE id = ?;
          ''', [batchId]);

          await txn.insert('stock_transactions', {
            'medicine_id': medicineId,
            'batch_id': batchId,
            'transaction_type': 'DISPENSED',
            'quantity': -currentRemaining,
            'unit_price': sellingPrice,
            'reference_id': visitId,
            'timestamp': now,
          });

          remainingDeduction -= currentRemaining;
        }
      }
    });

    await loadFromDatabase();
  }

  /// Register a new medicine AND create its initial batch transactionally
  Future<void> createMedicine({
    required String brandName,
    required String genericName,
    required String category,
    required List<String> symptoms,
    String? initialBatchNumber,
    int? initialQuantity,
    double? costPrice,
    double? sellingPrice,
    String? expiryDate,
  }) async {
    final db = await _dbService.database;
    final now = DateTime.now().toIso8601String();

    await db.transaction((txn) async {
      // 1. Insert into medicines catalog
      final medId = await txn.insert('medicines', {
        'brand_name': brandName,
        'generic_name': genericName,
        'category': category,
        'symptoms_json': jsonEncode(symptoms),
      });

      // 2. Register symptoms into master_symptoms
      for (var s in symptoms) {
        await txn.insert(
          'master_symptoms',
          {'name': s.toLowerCase().trim()},
          conflictAlgorithm: ConflictAlgorithm.ignore,
        );
      }

      // 3. If initial batch details were provided, create first batch + audit entry
      if (initialBatchNumber != null &&
          initialQuantity != null &&
          initialQuantity > 0 &&
          costPrice != null &&
          sellingPrice != null &&
          expiryDate != null) {
        final batchId = await txn.insert('medicine_batches', {
          'medicine_id': medId,
          'batch_number': initialBatchNumber.trim().toUpperCase(),
          'quantity_received': initialQuantity,
          'quantity_remaining': initialQuantity,
          'cost_price': costPrice,
          'selling_price': sellingPrice,
          'expiry_date': expiryDate,
          'received_date': now,
        });

        await txn.insert('stock_transactions', {
          'medicine_id': medId,
          'batch_id': batchId,
          'transaction_type': 'INWARD',
          'quantity': initialQuantity,
          'unit_price': costPrice,
          'reference_id': 'INITIAL_REGISTRATION',
          'timestamp': now,
        });
      }
    });

    await loadFromDatabase();
  }
}
