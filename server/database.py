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

        # 4. Master Categories Catalog (Editable & Seeded with 7 entries)
        conn.execute("""
            CREATE TABLE IF NOT EXISTS master_categories (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT UNIQUE NOT NULL
            );
        """)

        # 5. Master Packaging / Units Catalog (Tablets, Bottles, Boxes, etc.)
        conn.execute("""
            CREATE TABLE IF NOT EXISTS master_units (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                name TEXT UNIQUE NOT NULL
            );
        """)

        # 6. Medicines Catalog (with unit_type)
        conn.execute("""
            CREATE TABLE IF NOT EXISTS medicines (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                brand_name TEXT NOT NULL,
                generic_name TEXT NOT NULL,
                category TEXT NOT NULL,
                unit_type TEXT NOT NULL DEFAULT 'Tablets',
                symptoms_json TEXT NOT NULL
            );
        """)

        # Ensure unit_type column exists if table was created previously
        try:
            conn.execute("ALTER TABLE medicines ADD COLUMN unit_type TEXT NOT NULL DEFAULT 'Tablets';")
        except sqlite3.OperationalError:
            pass

        # 7. Medicine Batches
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

        # 8. Stock Transactions Ledger
        conn.execute("""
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
        """)

        # 9. Consultation Visits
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

        # 10. Clinical OPD Queue Table
        conn.execute("""
            CREATE TABLE IF NOT EXISTS clinic_queue (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                token_number INTEGER NOT NULL,
                patient_id TEXT NOT NULL,
                patient_name TEXT NOT NULL,
                patient_mobile TEXT NOT NULL,
                patient_gender TEXT NOT NULL,
                patient_dob TEXT NOT NULL,
                status TEXT NOT NULL, -- 'WAITING', 'IN_CONSULTATION', 'PHARMACY_PENDING', 'COMPLETED', 'CANCELLED'
                check_in_time TEXT NOT NULL,
                queue_date TEXT NOT NULL, -- YYYY-MM-DD for daily token reset
                visit_id TEXT,
                FOREIGN KEY (patient_id) REFERENCES patients (id)
            );
        """)

        # ==========================================
        # 11. FINANCIAL & BILLING ENGINE TABLES
        # ==========================================
        # Consultation Package Fee Rate Schedule (Versioned & Audited)
        conn.execute("""
            CREATE TABLE IF NOT EXISTS clinic_fee_schedules (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                fee_amount REAL NOT NULL,
                effective_from TEXT NOT NULL,
                effective_to TEXT, -- NULL means currently active
                reason_for_change TEXT NOT NULL
            );
        """)

        # Master Services & Consumables Catalog (Procedures, Masks, Tests)
        conn.execute("""
            CREATE TABLE IF NOT EXISTS master_services (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                service_code TEXT UNIQUE NOT NULL,
                name TEXT NOT NULL,
                category TEXT NOT NULL -- 'Procedure', 'Consumable', 'Diagnostic'
            );
        """)

        # Versioned Rates for Services (Append-only pricing history)
        conn.execute("""
            CREATE TABLE IF NOT EXISTS service_rate_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                service_id INTEGER NOT NULL,
                standard_price REAL NOT NULL,
                effective_from TEXT NOT NULL,
                effective_to TEXT, -- NULL means currently active
                FOREIGN KEY (service_id) REFERENCES master_services (id) ON DELETE CASCADE
            );
        """)

        # Immutable Invoices Ledger
        conn.execute("""
            CREATE TABLE IF NOT EXISTS invoices (
                id TEXT PRIMARY KEY,
                queue_id INTEGER,
                visit_id TEXT NOT NULL,
                patient_id TEXT NOT NULL,
                patient_name TEXT NOT NULL,
                base_consultation_fee REAL NOT NULL,
                items_json TEXT NOT NULL, -- Frozen snapshot of services & consumables
                subtotal REAL NOT NULL,
                discount_amount REAL NOT NULL DEFAULT 0.0,
                grand_total REAL NOT NULL,
                payment_method TEXT NOT NULL, -- 'Cash', 'Card', 'Online'
                created_at TEXT NOT NULL,
                invoice_date TEXT NOT NULL, -- YYYY-MM-DD for fast daily revenue queries
                FOREIGN KEY (patient_id) REFERENCES patients (id)
            );
        """)

        # ==========================================
        # 12. CLINIC & DOCTOR PROFILE SETTINGS
        # ==========================================
        conn.execute("""
            CREATE TABLE IF NOT EXISTS clinic_settings (
                id INTEGER PRIMARY KEY CHECK (id = 1),
                clinic_name TEXT NOT NULL,
                clinic_address TEXT NOT NULL,
                clinic_phone TEXT NOT NULL,
                clinic_tagline TEXT,
                doctor_name TEXT NOT NULL,
                doctor_qualifications TEXT NOT NULL,
                doctor_specialty TEXT NOT NULL,
                doctor_reg_number TEXT NOT NULL
            );
        """)

    _seed_initial_data(conn)
    conn.close()

def _seed_initial_data(conn: sqlite3.Connection):
    cursor = conn.cursor()

    # Seed the 7 Initial Categories
    initial_categories = [
        'Antibiotic',
        'Antipyretic / Analgesic',
        'Antacid / PPI',
        'Antihistamine',
        'Antihypertensive',
        'Antidiabetic',
        'Vitamin / Supplement'
    ]
    for cat in initial_categories:
        cursor.execute("INSERT OR IGNORE INTO master_categories (name) VALUES (?)", (cat,))

    # Seed Standard Packaging / Units
    initial_units = [
        'Tablets',
        'Capsules',
        'Bottles',
        'Boxes',
        'Vials',
        'Ampoules',
        'Tubes',
        'Sachets'
    ]
    for unit in initial_units:
        cursor.execute("INSERT OR IGNORE INTO master_units (name) VALUES (?)", (unit,))

    # Seed Symptoms
    cursor.execute("SELECT COUNT(*) FROM master_symptoms")
    if cursor.fetchone()[0] == 0:
        symptoms = [
            'fever', 'headache', 'body pain', 'bacterial infection', 'throat infection',
            'sinusitis', 'cough', 'acidity', 'gerd', 'heartburn', 'stomach burning',
            'allergy', 'sneezing', 'runny nose', 'itching', 'chest infection',
            'bronchitis', 'asthma', 'hypertension', 'diabetes'
        ]
        for s in symptoms:
            cursor.execute("INSERT OR IGNORE INTO master_symptoms (name) VALUES (?)", (s,))

    # Seed Default Consultation Fee Schedule (LKR 1,500.00 base package)
    cursor.execute("SELECT COUNT(*) FROM clinic_fee_schedules")
    if cursor.fetchone()[0] == 0:
        now = datetime.now().isoformat()
        cursor.execute("""
            INSERT INTO clinic_fee_schedules (fee_amount, effective_from, effective_to, reason_for_change)
            VALUES (1500.00, ?, NULL, 'Initial clinic fee schedule')
        """, (now,))

    # Seed Master Billable Services & Initial Versioned Rates (in LKR)
    cursor.execute("SELECT COUNT(*) FROM master_services")
    if cursor.fetchone()[0] == 0:
        now = datetime.now().isoformat()
        default_services = [
            ("SRV-NEB", "Nebulization Treatment", "Procedure", 1000.00),
            ("SRV-MASK", "Surgical Mask / PPE", "Consumable", 100.00),
            ("SRV-DRESS", "Wound Dressing / Bandage", "Procedure", 1500.00),
            ("SRV-GLUCOSE", "Random Blood Sugar Test", "Diagnostic", 500.00),
            ("SRV-INJ", "Intramuscular Injection", "Procedure", 500.00),
        ]
        for code, name, cat, price in default_services:
            cursor.execute("""
                INSERT INTO master_services (service_code, name, category)
                VALUES (?, ?, ?)
            """, (code, name, cat))
            srv_id = cursor.lastrowid

            cursor.execute("""
                INSERT INTO service_rate_history (service_id, standard_price, effective_from, effective_to)
                VALUES (?, ?, ?, NULL)
            """, (srv_id, price, now))

    # Seed Dynamic Clinic & Doctor Profile Settings
    cursor.execute("SELECT COUNT(*) FROM clinic_settings")
    if cursor.fetchone()[0] == 0:
        cursor.execute("""
            INSERT INTO clinic_settings (
                id, clinic_name, clinic_address, clinic_phone, clinic_tagline,
                doctor_name, doctor_qualifications, doctor_specialty, doctor_reg_number
            ) VALUES (
                1,
                'OmniClinic Medical Workstation',
                '124 Healthcare Boulevard, Colombo • Tel: +94 11 234 5678',
                '+94 11 234 5678',
                'Outpatient Medical Consultation File',
                'Dr. Arthur Vance, MBBS, MD',
                'MBBS, MD (Internal Medicine)',
                'Consultant Physician',
                'SLMC #948201'
            )
        """)

    # Seed Sample Patients
    cursor.execute("SELECT COUNT(*) FROM patients")
    if cursor.fetchone()[0] == 0:
        now = datetime.now().isoformat()

        cursor.execute("""
            INSERT INTO patients (id, full_name, mobile, dob, gender, address, emergency_contact, created_at)
            VALUES ('P-1001', 'Robert Chen', '9876543210', '1985-06-14', 'Male', '42 Elm Street', 'Linda (+1 555-0192)', ?)
        """, (now,))

        cursor.execute("""
            INSERT INTO patient_medical_profiles (patient_id, blood_group, allergies_json, chronic_conditions_json, maintenance_meds_json, surgeries_json, implants, updated_at)
            VALUES ('P-1001', 'O+', ?, ?, ?, ?, 'None', ?)
        """, (
            json.dumps([{'allergen': 'Penicillin', 'severity': 'HIGH', 'reaction': 'Anaphylaxis'}]),
            json.dumps(['Hypertension']),
            json.dumps(['Amlodipine 5mg']),
            json.dumps(['Appendectomy (2018)']),
            now
        ))

        sample_meds = [
            ('Dolo 650', 'Paracetamol', 'Antipyretic / Analgesic', 'Tablets', ['fever', 'headache', 'body pain'], 'LOT-DL-982', 200, 1.5, 2.5, 540),
            ('Augmentin 625 Duo', 'Amoxicillin + Clavulanic Acid', 'Antibiotic', 'Tablets', ['bacterial infection', 'throat infection'], 'LOT-AUG-401', 45, 12.0, 18.0, 300),
            ('Pan 40', 'Pantoprazole', 'Antacid / PPI', 'Tablets', ['acidity', 'gerd', 'heartburn'], 'LOT-PAN-112', 150, 5.0, 8.5, 420),
            ('Allegra 120mg', 'Fexofenadine', 'Antihistamine', 'Tablets', ['allergy', 'sneezing', 'runny nose'], 'LOT-ALG-773', 80, 8.0, 12.0, 360),
        ]

        for brand, generic, cat, unit, syms, batch, qty, cost, sell, exp_days in sample_meds:
            cursor.execute("""
                INSERT INTO medicines (brand_name, generic_name, category, unit_type, symptoms_json)
                VALUES (?, ?, ?, ?, ?)
            """, (brand, generic, cat, unit, json.dumps(syms)))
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