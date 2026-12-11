// lib/features/inventory/data/medicine_repository.dart
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/medicine.dart';
import '../models/medicine_batch.dart';

final medicineRepositoryProvider =
    ChangeNotifierProvider<MedicineRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  final repo = MedicineRepository(client);
  repo.loadFromDatabase();
  return repo;
});

class MedicineRepository extends ChangeNotifier {
  final ApiClient _client;
  List<Medicine> _medicines = [];
  List<String> _masterSymptoms = [];
  List<String> _categories = [];
  List<String> _units = [];
  bool _isLoading = true;

  MedicineRepository(this._client);

  List<Medicine> get medicines => List.unmodifiable(_medicines);
  List<String> get masterSymptoms => List.unmodifiable(_masterSymptoms);
  List<String> get categories => List.unmodifiable(_categories);
  List<String> get units => List.unmodifiable(_units);
  bool get isLoading => _isLoading;

  Future<void> loadFromDatabase() async {
    _isLoading = true;
    notifyListeners();

    try {
      final medRes = await _client.dio.get('/api/medicines');
      final List<dynamic> medData = medRes.data;
      _medicines = medData.map((m) {
        return Medicine(
          id: m['id'] as int,
          brandName: m['brandName'] as String,
          genericName: m['genericName'] as String,
          category: m['category'] as String,
          unitType: m['unitType'] as String? ?? 'Tablets',
          symptoms: List<String>.from(m['symptoms'] ?? []),
          totalStock: (m['totalStock'] as num?)?.toInt() ?? 0,
          activeSellingPrice:
              (m['activeSellingPrice'] as num?)?.toDouble() ?? 0.0,
          earliestExpiry: m['earliestExpiry'] as String?,
        );
      }).toList();

      final symRes = await _client.dio.get('/api/symptoms');
      _masterSymptoms = List<String>.from(symRes.data);

      final catRes = await _client.dio.get('/api/categories');
      _categories = List<String>.from(catRes.data);

      final unitRes = await _client.dio.get('/api/units');
      _units = List<String>.from(unitRes.data);
    } catch (e) {
      debugPrint("API Error loading medicines: $e");
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ==========================================
  // MEDICINE CRUD
  // ==========================================
  Future<void> updateMedicine({
    required int medicineId,
    required String brandName,
    required String genericName,
    required String category,
    required String unitType,
    required List<String> symptoms,
  }) async {
    await _client.dio.put(
      '/api/medicines/$medicineId',
      data: {
        'brand_name': brandName,
        'generic_name': genericName,
        'category': category,
        'unit_type': unitType,
        'symptoms': symptoms,
      },
    );
    await loadFromDatabase();
  }

  Future<void> deleteMedicine(int medicineId) async {
    await _client.dio.delete('/api/medicines/$medicineId');
    await loadFromDatabase();
  }

  // ==========================================
  // CATEGORIES MASTER MANAGEMENT
  // ==========================================
  Future<void> addCategory(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    await _client.dio.post('/api/categories', data: {'name': clean});
    await loadFromDatabase();
  }

  Future<void> renameCategory(String oldName, String newName) async {
    final clean = newName.trim();
    if (clean.isEmpty) return;
    await _client.dio
        .put('/api/categories/$oldName', data: {'new_name': clean});
    await loadFromDatabase();
  }

  Future<void> deleteCategory(String name) async {
    await _client.dio.delete('/api/categories/$name');
    await loadFromDatabase();
  }

  // ==========================================
  // PACKAGING UNITS MASTER MANAGEMENT
  // ==========================================
  Future<void> addUnit(String name) async {
    final clean = name.trim();
    if (clean.isEmpty) return;
    await _client.dio.post('/api/units', data: {'name': clean});
    await loadFromDatabase();
  }

  Future<void> renameUnit(String oldName, String newName) async {
    final clean = newName.trim();
    if (clean.isEmpty) return;
    await _client.dio.put('/api/units/$oldName', data: {'new_name': clean});
    await loadFromDatabase();
  }

  Future<void> deleteUnit(String name) async {
    await _client.dio.delete('/api/units/$name');
    await loadFromDatabase();
  }

  // ==========================================
  // BATCHES & SEARCH
  // ==========================================
  Future<List<Map<String, dynamic>>> getExpiringBatches() async {
    try {
      final res = await _client.dio.get('/api/inventory/batches/expiring');
      final List<dynamic> data = res.data;
      return data.map((b) => Map<String, dynamic>.from(b)).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<Medicine>> semanticSearch(String query) async {
    final cleanQ = query.trim().toLowerCase();
    if (cleanQ.isEmpty) return [];

    try {
      final res = await _client.dio
          .get('/api/medicines/search', queryParameters: {'q': cleanQ});
      final List<dynamic> data = res.data;
      return data.map((m) {
        return Medicine(
          id: m['id'] as int,
          brandName: m['brandName'] as String,
          genericName: m['genericName'] as String,
          category: m['category'] as String,
          unitType: m['unitType'] as String? ?? 'Tablets',
          symptoms: List<String>.from(m['symptoms'] ?? []),
          totalStock: (m['totalStock'] as num?)?.toInt() ?? 0,
          activeSellingPrice:
              (m['activeSellingPrice'] as num?)?.toDouble() ?? 0.0,
          earliestExpiry: m['earliestExpiry'] as String?,
        );
      }).toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<MedicineBatch>> getBatchesForMedicine(int medicineId) async {
    final res = await _client.dio.get('/api/medicines/$medicineId/batches');
    final List<dynamic> data = res.data;
    return data.map((b) {
      return MedicineBatch(
        id: b['id'] as int,
        medicineId: b['medicineId'] as int,
        batchNumber: b['batchNumber'] as String,
        quantityReceived: b['quantityReceived'] as int,
        quantityRemaining: b['quantityRemaining'] as int,
        costPrice: (b['costPrice'] as num).toDouble(),
        sellingPrice: (b['sellingPrice'] as num).toDouble(),
        expiryDate: DateTime.parse(b['expiryDate'] as String),
        receivedDate: DateTime.parse(b['receivedDate'] as String),
      );
    }).toList();
  }

  Future<void> receiveNewBatch({
    required int medicineId,
    required String batchNumber,
    required int quantity,
    required double costPrice,
    required double sellingPrice,
    required String expiryDate,
  }) async {
    await _client.dio.post(
      '/api/medicines/$medicineId/batches',
      data: {
        'batch_number': batchNumber,
        'quantity': quantity,
        'cost_price': costPrice,
        'selling_price': sellingPrice,
        'expiry_date': expiryDate,
      },
    );
    await loadFromDatabase();
  }

  Future<void> createMedicine({
    required String brandName,
    required String genericName,
    required String category,
    String unitType = 'Tablets',
    required List<String> symptoms,
    String? initialBatchNumber,
    int? initialQuantity,
    double? costPrice,
    double? sellingPrice,
    String? expiryDate,
  }) async {
    await _client.dio.post(
      '/api/medicines',
      data: {
        'brand_name': brandName,
        'generic_name': genericName,
        'category': category,
        'unit_type': unitType,
        'symptoms': symptoms,
        'initial_batch_number': initialBatchNumber,
        'initial_quantity': initialQuantity,
        'cost_price': costPrice,
        'selling_price': sellingPrice,
        'expiry_date': expiryDate,
      },
    );
    await loadFromDatabase();
  }
}
