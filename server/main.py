# server/main.py
from fastapi import FastAPI, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from datetime import datetime
import json
from database import get_db, init_db
from models import (
    PatientCreate, MedicalProfileUpdate, MedicineCreate,
    BatchReceive, VisitCreate
)

app = FastAPI(title="OmniClinic EMR Local Server", version="1.0.0")

# Enable CORS for local network access
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

@app.on_event("startup")
def startup_event():
    init_db()

# ==========================================
# 1. PATIENT DEMOGRAPHICS
# ==========================================
@app.get("/api/patients")
def get_patients():
    conn = get_db()
    rows = conn.execute("SELECT * FROM patients ORDER BY created_at DESC").fetchall()
    conn.close()
    return [dict(r) for r in rows]

@app.get("/api/patients/search")
def search_patients(q: str):
    clean_q = f"%{q.strip().lower()}%"
    conn = get_db()
    rows = conn.execute("""
        SELECT * FROM patients
        WHERE lower(full_name) LIKE ? OR mobile LIKE ? OR dob LIKE ?
        ORDER BY created_at DESC LIMIT 10
    """, (clean_q, clean_q, clean_q)).fetchall()
    conn.close()
    return [dict(r) for r in rows]

@app.post("/api/patients")
def create_patient(data: PatientCreate):
    conn = get_db()
    cursor = conn.cursor()
    cursor.execute("SELECT COUNT(*) FROM patients")
    count = cursor.fetchone()[0]
    patient_id = f"P-{1000 + count + 1}"
    now = datetime.now().isoformat()

    with conn:
        cursor.execute("""
            INSERT INTO patients (id, full_name, mobile, dob, gender, address, emergency_contact, created_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """, (patient_id, data.full_name, data.mobile, data.dob, data.gender, data.address, data.emergency_contact, now))

        cursor.execute("""
            INSERT INTO patient_medical_profiles (patient_id, blood_group, is_pregnant, allergies_json, chronic_conditions_json, maintenance_meds_json, surgeries_json, implants, updated_at)
            VALUES (?, ?, 0, '[]', '[]', '[]', '[]', 'None', ?)
        """, (patient_id, data.initial_blood_group or 'Unknown', now))

    conn.close()
    return {"id": patient_id, **data.dict(), "created_at": now}

# ==========================================
# 2. DECOUPLED MEDICAL PASSPORT
# ==========================================
@app.get("/api/patients/{patient_id}/medical-profile")
def get_medical_profile(patient_id: str):
    conn = get_db()
    row = conn.execute("SELECT * FROM patient_medical_profiles WHERE patient_id = ?", (patient_id,)).fetchone()
    conn.close()
    if not row:
        return {
            "patientId": patient_id,
            "bloodGroup": "Unknown",
            "isPregnant": False,
            "allergies": [],
            "chronicConditions": [],
            "maintenanceMeds": [],
            "surgeries": [],
            "implants": "None",
            "updatedAt": datetime.now().isoformat()
        }

    return {
        "patientId": row["patient_id"],
        "bloodGroup": row["blood_group"],
        "isPregnant": bool(row["is_pregnant"]),
        "allergies": json.loads(row["allergies_json"]),
        "chronicConditions": json.loads(row["chronic_conditions_json"]),
        "maintenanceMeds": json.loads(row["maintenance_meds_json"]),
        "surgeries": json.loads(row["surgeries_json"]),
        "implants": row["implants"],
        "updatedAt": row["updated_at"]
    }

@app.put("/api/patients/{patient_id}/medical-profile")
def update_medical_profile(patient_id: str, data: MedicalProfileUpdate):
    conn = get_db()
    now = datetime.now().isoformat()
    with conn:
        conn.execute("""
            INSERT INTO patient_medical_profiles (patient_id, blood_group, is_pregnant, allergies_json, chronic_conditions_json, maintenance_meds_json, surgeries_json, implants, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(patient_id) DO UPDATE SET
                blood_group = excluded.blood_group,
                is_pregnant = excluded.is_pregnant,
                allergies_json = excluded.allergies_json,
                chronic_conditions_json = excluded.chronic_conditions_json,
                maintenance_meds_json = excluded.maintenance_meds_json,
                surgeries_json = excluded.surgeries_json,
                implants = excluded.implants,
                updated_at = excluded.updated_at
        """, (
            patient_id,
            data.blood_group,
            1 if data.is_pregnant else 0,
            json.dumps([a.dict() for a in data.allergies]),
            json.dumps(data.chronic_conditions),
            json.dumps(data.maintenance_meds),
            json.dumps(data.surgeries),
            data.implants,
            now
        ))
    conn.close()
    return {"status": "success"}

# ==========================================
# 3. MEDICINES, BATCHES & FEFO ENGINE
# ==========================================
@app.get("/api/medicines")
def get_medicines():
    conn = get_db()
    rows = conn.execute("""
        SELECT 
            m.id, m.brand_name, m.generic_name, m.category, m.symptoms_json,
            COALESCE(SUM(b.quantity_remaining), 0) AS total_stock,
            (
                SELECT b2.selling_price 
                FROM medicine_batches b2 
                WHERE b2.medicine_id = m.id AND b2.quantity_remaining > 0
                ORDER BY b2.expiry_date ASC, b2.id ASC LIMIT 1
            ) AS active_selling_price,
            (
                SELECT b3.expiry_date 
                FROM medicine_batches b3 
                WHERE b3.medicine_id = m.id AND b3.quantity_remaining > 0
                ORDER BY b3.expiry_date ASC, b3.id ASC LIMIT 1
            ) AS earliest_expiry
        FROM medicines m
        LEFT JOIN medicine_batches b ON m.id = b.medicine_id AND b.quantity_remaining > 0
        GROUP BY m.id
        ORDER BY m.id DESC;
    """).fetchall()
    conn.close()

    return [
        {
            "id": r["id"],
            "brandName": r["brand_name"],
            "genericName": r["generic_name"],
            "category": r["category"],
            "symptoms": json.loads(r["symptoms_json"]),
            "totalStock": int(r["total_stock"]),
            "activeSellingPrice": float(r["active_selling_price"] or 0.0),
            "earliestExpiry": r["earliest_expiry"]
        }
        for r in rows
    ]

@app.get("/api/medicines/search")
def semantic_search_medicines(q: str):
    clean_q = q.strip().lower()
    if not clean_q:
        return []
    all_meds = get_medicines()
    return [
        m for m in all_meds
        if clean_q in m["brandName"].lower()
        or clean_q in m["genericName"].lower()
        or any(clean_q in s.lower() for s in m["symptoms"])
    ]

@app.get("/api/medicines/{medicine_id}/batches")
def get_medicine_batches(medicine_id: int):
    conn = get_db()
    rows = conn.execute("""
        SELECT * FROM medicine_batches 
        WHERE medicine_id = ? 
        ORDER BY received_date DESC, id DESC
    """, (medicine_id,)).fetchall()
    conn.close()
    return [
        {
            "id": r["id"],
            "medicineId": r["medicine_id"],
            "batchNumber": r["batch_number"],
            "quantityReceived": r["quantity_received"],
            "quantityRemaining": r["quantity_remaining"],
            "costPrice": float(r["cost_price"]),
            "sellingPrice": float(r["selling_price"]),
            "expiryDate": r["expiry_date"],
            "receivedDate": r["received_date"]
        }
        for r in rows
    ]

@app.post("/api/medicines")
def create_medicine(data: MedicineCreate):
    conn = get_db()
    cursor = conn.cursor()
    now = datetime.now().isoformat()

    with conn:
        cursor.execute("""
            INSERT INTO medicines (brand_name, generic_name, category, symptoms_json)
            VALUES (?, ?, ?, ?)
        """, (data.brand_name, data.generic_name, data.category, json.dumps(data.symptoms)))
        med_id = cursor.lastrowid

        for s in data.symptoms:
            cursor.execute("INSERT OR IGNORE INTO master_symptoms (name) VALUES (?)", (s.lower().strip(),))

        if data.initial_batch_number and data.initial_quantity and data.initial_quantity > 0:
            cursor.execute("""
                INSERT INTO medicine_batches (medicine_id, batch_number, quantity_received, quantity_remaining, cost_price, selling_price, expiry_date, received_date)
                VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            """, (
                med_id, data.initial_batch_number.upper(), data.initial_quantity, data.initial_quantity,
                data.cost_price or 5.0, data.selling_price or 8.5, data.expiry_date or now[:10], now
            ))
            batch_id = cursor.lastrowid

            cursor.execute("""
                INSERT INTO stock_transactions (medicine_id, batch_id, transaction_type, quantity, unit_price, reference_id, timestamp)
                VALUES (?, ?, 'INWARD', ?, ?, 'INITIAL_REGISTRATION', ?)
            """, (med_id, batch_id, data.initial_quantity, data.cost_price or 5.0, now))

    conn.close()
    return {"id": med_id, "status": "created"}

@app.post("/api/medicines/{medicine_id}/batches")
def receive_batch(medicine_id: int, data: BatchReceive):
    conn = get_db()
    cursor = conn.cursor()
    now = datetime.now().isoformat()

    with conn:
        cursor.execute("""
            INSERT INTO medicine_batches (medicine_id, batch_number, quantity_received, quantity_remaining, cost_price, selling_price, expiry_date, received_date)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        """, (medicine_id, data.batch_number.upper(), data.quantity, data.quantity, data.cost_price, data.selling_price, data.expiry_date, now))
        batch_id = cursor.lastrowid

        cursor.execute("""
            INSERT INTO stock_transactions (medicine_id, batch_id, transaction_type, quantity, unit_price, reference_id, timestamp)
            VALUES (?, ?, 'INWARD', ?, ?, 'BATCH_RECEIVE', ?)
        """, (medicine_id, batch_id, data.quantity, data.cost_price, now))

    conn.close()
    return {"status": "success", "batch_id": batch_id}

@app.get("/api/symptoms")
def get_master_symptoms():
    conn = get_db()
    rows = conn.execute("SELECT name FROM master_symptoms ORDER BY name ASC").fetchall()
    conn.close()
    return [r["name"] for r in rows]

# ==========================================
# 4. CONSULTATION & FEFO DISPENSING
# ==========================================
@app.post("/api/visits")
def save_visit_and_dispense_fefo(data: VisitCreate):
    conn = get_db()
    cursor = conn.cursor()
    now = datetime.now().isoformat()

    with conn:
        # 1. Insert Visit record (saving clinical_data JSON)
        cursor.execute("""
            INSERT INTO visits (id, patient_id, visit_date, chief_complaints, clinical_data, prescriptions)
            VALUES (?, ?, ?, ?, ?, ?)
        """, (
            data.visitId,
            data.patientId,
            now,
            data.chiefComplaints,
            json.dumps(data.clinicalData),
            json.dumps([p.dict() for p in data.prescriptions])
        ))

        # 2. Transactional FEFO Dispensing per prescribed item
        for item in data.prescriptions:
            if item.medicineId <= 0:
                continue

            quantity_to_deduct = item.durationDays * 2 # Standard dosage deduction

            # Fetch batches ordered by earliest expiry (FEFO)
            active_batches = cursor.execute("""
                SELECT id, quantity_remaining, selling_price 
                FROM medicine_batches
                WHERE medicine_id = ? AND quantity_remaining > 0
                ORDER BY expiry_date ASC, id ASC
            """, (item.medicineId,)).fetchall()

            for batch in active_batches:
                if quantity_to_deduct <= 0:
                    break

                batch_id = batch["id"]
                current_rem = batch["quantity_remaining"]
                price = float(batch["selling_price"])

                if current_rem >= quantity_to_deduct:
                    cursor.execute("""
                        UPDATE medicine_batches SET quantity_remaining = quantity_remaining - ? WHERE id = ?
                    """, (quantity_to_deduct, batch_id))

                    cursor.execute("""
                        INSERT INTO stock_transactions (medicine_id, batch_id, transaction_type, quantity, unit_price, reference_id, timestamp)
                        VALUES (?, ?, 'DISPENSED', ?, ?, ?, ?)
                    """, (item.medicineId, batch_id, -quantity_to_deduct, price, data.visitId, now))

                    quantity_to_deduct = 0
                else:
                    cursor.execute("""
                        UPDATE medicine_batches SET quantity_remaining = 0 WHERE id = ?
                    """, (batch_id,))

                    cursor.execute("""
                        INSERT INTO stock_transactions (medicine_id, batch_id, transaction_type, quantity, unit_price, reference_id, timestamp)
                        VALUES (?, ?, 'DISPENSED', ?, ?, ?, ?)
                    """, (item.medicineId, batch_id, -current_rem, price, data.visitId, now))

                    quantity_to_deduct -= current_rem

    conn.close()
    return {"status": "success", "visitId": data.visitId}

@app.get("/api/patients/{patient_id}/visits")
def get_patient_visit_history(patient_id: str):
    conn = get_db()
    rows = conn.execute("""
        SELECT * FROM visits WHERE patient_id = ? ORDER BY visit_date DESC
    """, (patient_id,)).fetchall()
    conn.close()

    return [
        {
            "id": r["id"],
            "patientId": r["patient_id"],
            "visitDate": r["visit_date"],
            "chiefComplaints": r["chief_complaints"],
            "clinicalData": json.loads(r["clinical_data"]),
            "prescriptions": json.loads(r["prescriptions"])
        }
        for r in rows
    ]