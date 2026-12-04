import 'dart:convert';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});

class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final appDocDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(appDocDir.path, 'OmniClinic', 'clinic.db');

    await Directory(p.dirname(dbPath)).create(recursive: true);

    return await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 2, // Incremented to version 2
        onCreate: _onCreate,
        onUpgrade: _onUpgrade,
        onConfigure: (db) async {
          await db.execute('PRAGMA journal_mode = WAL;');
          await db.execute('PRAGMA foreign_keys = ON;');
        },
      ),
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // 1. Patients Table
    await db.execute('''
      CREATE TABLE patients (
        id TEXT PRIMARY KEY,
        full_name TEXT NOT NULL,
        mobile TEXT NOT NULL,
        dob TEXT NOT NULL,
        gender TEXT NOT NULL,
        blood_group TEXT NOT NULL,
        allergies TEXT,
        address TEXT,
        created_at TEXT NOT NULL
      );
    ''');

    // 2. Master Symptoms Catalog
    await db.execute('''
      CREATE TABLE master_symptoms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT UNIQUE NOT NULL
      );
    ''');

    // 3. Medicines Master Catalog (Catalog info only - stock & prices live in batches)
    await db.execute('''
      CREATE TABLE medicines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        brand_name TEXT NOT NULL,
        generic_name TEXT NOT NULL,
        category TEXT NOT NULL,
        symptoms_json TEXT NOT NULL
      );
    ''');

    // 4. Medicine Batches (Lot Tracking, Expiry, Cost, Selling Price)
    await db.execute('''
      CREATE TABLE medicine_batches (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicine_id INTEGER NOT NULL,
        batch_number TEXT NOT NULL,
        quantity_received INTEGER NOT NULL,
        quantity_remaining INTEGER NOT NULL,
        cost_price REAL NOT NULL,
        selling_price REAL NOT NULL,
        expiry_date TEXT NOT NULL,
        received_date TEXT NOT NULL,
        FOREIGN KEY (medicine_id) REFERENCES medicines (id) ON DELETE CASCADE
      );
    ''');

    // 5. Stock Transactions (Append-Only Audit Ledger)
    await db.execute('''
      CREATE TABLE stock_transactions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        medicine_id INTEGER NOT NULL,
        batch_id INTEGER NOT NULL,
        transaction_type TEXT NOT NULL, -- 'INWARD' or 'DISPENSED'
        quantity INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        reference_id TEXT, -- visit_id or invoice_no
        timestamp TEXT NOT NULL,
        FOREIGN KEY (medicine_id) REFERENCES medicines (id),
        FOREIGN KEY (batch_id) REFERENCES medicine_batches (id)
      );
    ''');

    // 6. Visits Table
    await db.execute('''
      CREATE TABLE visits (
        id TEXT PRIMARY KEY,
        patient_id TEXT NOT NULL,
        visit_date TEXT NOT NULL,
        chief_complaints TEXT,
        clinical_data JSON NOT NULL,
        prescriptions JSON NOT NULL,
        FOREIGN KEY (patient_id) REFERENCES patients (id)
      );
    ''');

    await _seedInitialData(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      // Create new Batch & Ledger tables if upgrading from v1
      await db.execute('''
        CREATE TABLE IF NOT EXISTS medicine_batches (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          medicine_id INTEGER NOT NULL,
          batch_number TEXT NOT NULL,
          quantity_received INTEGER NOT NULL,
          quantity_remaining INTEGER NOT NULL,
          cost_price REAL NOT NULL,
          selling_price REAL NOT NULL,
          expiry_date TEXT NOT NULL,
          received_date TEXT NOT NULL,
          FOREIGN KEY (medicine_id) REFERENCES medicines (id) ON DELETE CASCADE
        );
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS stock_transactions (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          medicine_id INTEGER NOT NULL,
          batch_id INTEGER NOT NULL,
          transaction_type TEXT NOT NULL,
          quantity INTEGER NOT NULL,
          unit_price REAL NOT NULL,
          reference_id TEXT,
          timestamp TEXT NOT NULL,
          FOREIGN KEY (medicine_id) REFERENCES medicines (id),
          FOREIGN KEY (batch_id) REFERENCES medicine_batches (id)
        );
      ''');

      // Seed initial batches for existing medicines
      await _seedBatchesForExistingMedicines(db);
    }
  }

  Future<void> _seedBatchesForExistingMedicines(Database db) async {
    final meds = await db.query('medicines');
    final now = DateTime.now();

    for (var med in meds) {
      final medId = med['id'] as int;
      final batchId = await db.insert('medicine_batches', {
        'medicine_id': medId,
        'batch_number': 'LOT-INIT-${100 + medId}',
        'quantity_received': 100,
        'quantity_remaining': 100,
        'cost_price': 5.0,
        'selling_price': 8.5,
        'expiry_date':
            now.add(const Duration(days: 365)).toIso8601String().split('T')[0],
        'received_date': now.toIso8601String(),
      });

      await db.insert('stock_transactions', {
        'medicine_id': medId,
        'batch_id': batchId,
        'transaction_type': 'INWARD',
        'quantity': 100,
        'unit_price': 5.0,
        'reference_id': 'INITIAL_MIGRATION',
        'timestamp': now.toIso8601String(),
      });
    }
  }

  Future<void> _seedInitialData(Database db) async {
    // Seed Master Symptoms
    final defaultSymptoms = [
      'fever',
      'headache',
      'body pain',
      'bacterial infection',
      'throat infection',
      'sinusitis',
      'cough',
      'acidity',
      'gerd',
      'heartburn',
      'stomach burning',
      'allergy',
      'sneezing',
      'runny nose',
      'itching',
      'chest infection',
      'bronchitis',
      'asthma',
      'hypertension',
      'diabetes'
    ];

    for (var s in defaultSymptoms) {
      await db.insert('master_symptoms', {'name': s});
    }

    // Seed Sample Patients
    await db.insert('patients', {
      'id': 'P-1001',
      'full_name': 'Robert Chen',
      'mobile': '9876543210',
      'dob': '1985-06-14',
      'gender': 'Male',
      'blood_group': 'O+',
      'allergies': 'Penicillin',
      'address': '42 Elm Street, Springfield',
      'created_at': DateTime.now().toIso8601String(),
    });

    await db.insert('patients', {
      'id': 'P-1002',
      'full_name': 'Sarah Jenkins',
      'mobile': '9845123456',
      'dob': '1992-11-23',
      'gender': 'Female',
      'blood_group': 'A+',
      'allergies': 'None',
      'address': '109 Baker Avenue, Springfield',
      'created_at': DateTime.now().toIso8601String(),
    });

    // Seed Sample Medicines & Initial Batches
    final sampleMeds = [
      {
        'brand': 'Dolo 650',
        'generic': 'Paracetamol',
        'cat': 'Antipyretic / Analgesic',
        'symptoms': ['fever', 'headache', 'body pain'],
        'batch': 'LOT-DL-982',
        'qty': 200,
        'cost': 1.5,
        'sell': 2.5,
        'expDays': 540
      },
      {
        'brand': 'Augmentin 625 Duo',
        'generic': 'Amoxicillin + Clavulanic Acid',
        'cat': 'Antibiotic',
        'symptoms': ['bacterial infection', 'throat infection', 'sinusitis'],
        'batch': 'LOT-AUG-401',
        'qty': 45,
        'cost': 12.0,
        'sell': 18.0,
        'expDays': 300
      },
      {
        'brand': 'Pan 40',
        'generic': 'Pantoprazole',
        'cat': 'Antacid / PPI',
        'symptoms': ['acidity', 'gerd', 'heartburn', 'stomach burning'],
        'batch': 'LOT-PAN-112',
        'qty': 150,
        'cost': 5.0,
        'sell': 8.5,
        'expDays': 420
      },
      {
        'brand': 'Allegra 120mg',
        'generic': 'Fexofenadine',
        'cat': 'Antihistamine',
        'symptoms': ['allergy', 'sneezing', 'runny nose', 'itching'],
        'batch': 'LOT-ALG-773',
        'qty': 80,
        'cost': 8.0,
        'sell': 12.0,
        'expDays': 360
      },
    ];

    final now = DateTime.now();

    for (var m in sampleMeds) {
      final medId = await db.insert('medicines', {
        'brand_name': m['brand'],
        'generic_name': m['generic'],
        'category': m['cat'],
        'symptoms_json': jsonEncode(m['symptoms']),
      });

      final batchId = await db.insert('medicine_batches', {
        'medicine_id': medId,
        'batch_number': m['batch'],
        'quantity_received': m['qty'],
        'quantity_remaining': m['qty'],
        'cost_price': m['cost'],
        'selling_price': m['sell'],
        'expiry_date': now
            .add(Duration(days: m['expDays'] as int))
            .toIso8601String()
            .split('T')[0],
        'received_date': now.toIso8601String(),
      });

      await db.insert('stock_transactions', {
        'medicine_id': medId,
        'batch_id': batchId,
        'transaction_type': 'INWARD',
        'quantity': m['qty'],
        'unit_price': m['cost'],
        'reference_id': 'INITIAL_STOCK',
        'timestamp': now.toIso8601String(),
      });
    }
  }
}
