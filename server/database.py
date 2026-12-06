# server/database.py
import sqlite3
import json
import os
from datetime import datetime, timedelta

DB_FILE = os.path.join(os.path.dirname(__file__), "clinic.db")

def get_db():
    conn = sqlite3.connect(DB_FILE, check_same_thread=False)
    conn.row_factory = sqlite3.Row
    conn.execute("PRAGMA journal_mode = WAL;")
    conn.execute("PRAGMA foreign_keys = ON;")
    return conn

def init_db():
    conn = get_db()
    with conn:
        # 1. Pure Administrative Patients
        conn.execute("""
            CREATE TABLE IF NOT EXISTS patients (
                id TEXT PRIMARY KEY,
                full_name TEXT NOT NULL,
                mobile TEXT NOT NULL,
                dob TEXT NOT NULL,
                gender TEXT NOT NULL,
                address TEXT,
                emergency_contact TEXT,
                created_at TEXT NOT NULL
            );
        """)

        # 2. Longitudinal Clinical Profile (Decoupled)
        conn.execute("""
            CREATE TABLE IF NOT EXISTS patient_medical_profiles (
                patient_id TEXT PRIMARY KEY,
                blood_group TEXT DEFAULT 'Unknown',
                is_pregnant INTEGER DEFAULT 0,
                allergies_json TEXT NOT NULL,
                chronic_conditions_json TEXT NOT NULL,
                maintenance_meds_json TEXT NOT NULL,
                surgeries_json TEXT NOT NULL,
                implants TEXT,
                updated_at TEXT NOT NULL,
                FOREIGN KEY (patient_id) REFERENCES patients (id) ON DELETE CASCADE
            );
        """)

        # 3. Master Symptoms Catalog
        conn.execute("""
            CREATE TABLE IF NOT EXISTS master_symptoms (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT UNIQUE NOT NULL
            );
        """)

        # 4. Medicines Catalog
        conn.execute("""
            CREATE TABLE IF NOT EXISTS medicines (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                brand_name TEXT NOT NULL,
                generic_name TEXT NOT NULL,
                category TEXT NOT NULL,
                symptoms_json TEXT NOT NULL
            );
        """)

        # 5. Medicine Batches (Lots & Expiry)
        conn.execute("""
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
        """)

        # 6. Stock Transactions Ledger (Audit Trail)
        conn.execute("""
            CREATE TABLE IF NOT EXISTS stock_transactions (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                medicine_id INTEGER NOT NULL,
                batch_id INTEGER NOT NULL,
                transaction_type TEXT NOT NULL, -- 'INWARD' or 'DISPENSED'
                quantity INTEGER NOT NULL,
                unit_price REAL NOT NULL,
                reference_id TEXT,
                timestamp TEXT NOT NULL,
                FOREIGN KEY (medicine_id) REFERENCES medicines (id),
                FOREIGN KEY (batch_id) REFERENCES medicine_batches (id)
            );
        """)

        # 7. Consultation Visits
        conn.execute("""
            CREATE TABLE IF NOT EXISTS visits (
                id TEXT PRIMARY KEY,
                patient_id TEXT NOT NULL,
                visit_date TEXT NOT NULL,
                chief_complaints TEXT,
                clinical_data JSON NOT NULL,
                prescriptions JSON NOT NULL,
                FOREIGN KEY (patient_id) REFERENCES patients (id)
            );
        """)

    _seed_initial_data(conn)
    conn.close()

def _seed_initial_data(conn: sqlite3.Connection):
    cursor = conn.cursor()
    cursor.execute("SELECT COUNT(*) FROM master_symptoms")
    if cursor.fetchone()[0] > 0:
        return # Already seeded

    now = datetime.now().isoformat()

    # 1. Seed Symptoms
    symptoms = [
        'fever', 'headache', 'body pain', 'bacterial infection', 'throat infection',
        'sinusitis', 'cough', 'acidity', 'gerd', 'heartburn', 'stomach burning',
        'allergy', 'sneezing', 'runny nose', 'itching', 'chest infection',
        'bronchitis', 'asthma', 'hypertension', 'diabetes'
    ]
    for s in symptoms:
        cursor.execute("INSERT OR IGNORE INTO master_symptoms (name) VALUES (?)", (s,))

    # 2. Seed Sample Patients
    cursor.execute("""
        INSERT INTO patients (id, full_name, mobile, dob, gender, address, emergency_contact, created_at)
        VALUES ('P-1001', 'Robert Chen', '9876543210', '1985-06-14', 'Male', '42 Elm Street', 'Linda (+1 555-0192)', ?)
    """, (now,))

    cursor.execute("""
        INSERT INTO patients (id, full_name, mobile, dob, gender, address, emergency_contact, created_at)
        VALUES ('P-1002', 'Sarah Jenkins', '9845123456', '1992-11-23', 'Female', '109 Baker Ave', 'Mark (+1 555-0144)', ?)
    """, (now,))

    # 3. Seed Medical Profiles
    cursor.execute("""
        INSERT INTO patient_medical_profiles (patient_id, blood_group, is_pregnant, allergies_json, chronic_conditions_json, maintenance_meds_json, surgeries_json, implants, updated_at)
        VALUES ('P-1001', 'O+', 0, ?, ?, ?, ?, 'None', ?)
    """, (
        json.dumps([{'allergen': 'Penicillin', 'severity': 'HIGH', 'reaction': 'Anaphylaxis'}]),
        json.dumps(['Hypertension']),
        json.dumps(['Amlodipine 5mg']),
        json.dumps(['Appendectomy (2018)']),
        now
    ))

    cursor.execute("""
        INSERT INTO patient_medical_profiles (patient_id, blood_group, is_pregnant, allergies_json, chronic_conditions_json, maintenance_meds_json, surgeries_json, implants, updated_at)
        VALUES ('P-1002', 'A+', 1, ?, ?, ?, ?, 'None', ?)
    """, (
        json.dumps([{'allergen': 'Sulfa', 'severity': 'MODERATE', 'reaction': 'Hives'}]),
        json.dumps(['Bronchial Asthma']),
        json.dumps(['Salbutamol Inhaler']),
        json.dumps([]),
        now
    ))

    # 4. Seed Medicines & Batches
    sample_meds = [
        ('Dolo 650', 'Paracetamol', 'Antipyretic / Analgesic', ['fever', 'headache', 'body pain'], 'LOT-DL-982', 200, 1.5, 2.5, 540),
        ('Augmentin 625 Duo', 'Amoxicillin + Clavulanic Acid', 'Antibiotic', ['bacterial infection', 'throat infection'], 'LOT-AUG-401', 45, 12.0, 18.0, 300),
        ('Pan 40', 'Pantoprazole', 'Antacid / PPI', ['acidity', 'gerd', 'heartburn'], 'LOT-PAN-112', 150, 5.0, 8.5, 420),
        ('Allegra 120mg', 'Fexofenadine', 'Antihistamine', ['allergy', 'sneezing', 'runny nose'], 'LOT-ALG-773', 80, 8.0, 12.0, 360),
    ]

    for brand, generic, cat, syms, batch, qty, cost, sell, exp_days in sample_meds:
        cursor.execute("""
            INSERT INTO medicines (brand_name, generic_name, category, symptoms_json)
            VALUES (?, ?, ?, ?)
        """, (brand, generic, cat, json.dumps(syms)))
        med_id = cursor.lastrowid

        exp_date = (datetime.now() + timedelta(days=exp_days)).strftime("%Y-%m-%d")

        cursor.execute("""
            INSERT INTO medicine_batches (medicine_id, batch_number, quantity_received, quantity_remaining, cost_price, selling_price, expiry_date, received_date)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """, (med_id, batch, qty, qty, cost, sell, exp_date, now))
        batch_id = cursor.lastrowid

        cursor.execute("""
            INSERT INTO stock_transactions (medicine_id, batch_id, transaction_type, quantity, unit_price, reference_id, timestamp)
            VALUES (?, ?, 'INWARD', ?, ?, 'INITIAL_SEED', ?)
        """, (med_id, batch_id, qty, cost, now))

    conn.commit()