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
    // 1. Initialize FFI for desktop (Windows / macOS / Linux)
    if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    // 2. Locate local App Documents directory for clinic.db
    final appDocDir = await getApplicationDocumentsDirectory();
    final dbPath = p.join(appDocDir.path, 'OmniClinic', 'clinic.db');

    // Ensure directory exists
    await Directory(p.dirname(dbPath)).create(recursive: true);

    return await databaseFactory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: _onCreate,
        onConfigure: (db) async {
          // Enable WAL mode & Foreign Keys for high-performance concurrent reads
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

    // 2. Master Symptoms Catalog (Controlled Vocabulary to prevent duplicates)
    await db.execute('''
      CREATE TABLE master_symptoms (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT UNIQUE NOT NULL
      );
    ''');

    // 3. Medicines Inventory Table
    await db.execute('''
      CREATE TABLE medicines (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        brand_name TEXT NOT NULL,
        generic_name TEXT NOT NULL,
        category TEXT NOT NULL,
        stock_qty INTEGER NOT NULL,
        unit_price REAL NOT NULL,
        symptoms_json TEXT NOT NULL -- Standardized JSON list of symptoms
      );
    ''');

    // 4. Consultation Visits Table (Relational + NoSQL JSON)
    await db.execute('''
      CREATE TABLE visits (
        id TEXT PRIMARY KEY,
        patient_id TEXT NOT NULL,
        visit_date TEXT NOT NULL,
        chief_complaints TEXT,
        clinical_data JSON NOT NULL, -- NoSQL JSON for BP, Pulse, Dynamic key-values
        prescriptions JSON NOT NULL, -- JSON list of prescribed items
        FOREIGN KEY (patient_id) REFERENCES patients (id)
      );
    ''');

    // Pre-seed Standard Symptoms & Medicines
    await _seedInitialData(db);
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
      'diabetes',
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

    // Seed Sample Medicines
    await db.insert('medicines', {
      'brand_name': 'Dolo 650',
      'generic_name': 'Paracetamol',
      'category': 'Antipyretic / Analgesic',
      'stock_qty': 240,
      'unit_price': 2.5,
      'symptoms_json': jsonEncode(['fever', 'headache', 'body pain']),
    });

    await db.insert('medicines', {
      'brand_name': 'Augmentin 625 Duo',
      'generic_name': 'Amoxicillin + Clavulanic Acid',
      'category': 'Antibiotic',
      'stock_qty': 45,
      'unit_price': 18.0,
      'symptoms_json':
          jsonEncode(['bacterial infection', 'throat infection', 'sinusitis']),
    });

    await db.insert('medicines', {
      'brand_name': 'Pan 40',
      'generic_name': 'Pantoprazole',
      'category': 'Antacid / PPI',
      'stock_qty': 180,
      'unit_price': 8.5,
      'symptoms_json':
          jsonEncode(['acidity', 'gerd', 'heartburn', 'stomach burning']),
    });

    await db.insert('medicines', {
      'brand_name': 'Allegra 120mg',
      'generic_name': 'Fexofenadine',
      'category': 'Antihistamine',
      'stock_qty': 85,
      'unit_price': 12.0,
      'symptoms_json':
          jsonEncode(['allergy', 'sneezing', 'runny nose', 'itching']),
    });
  }
}
