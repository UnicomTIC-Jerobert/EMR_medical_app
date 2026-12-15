# server/main.py
from fastapi import FastAPI, HTTPException, WebSocket, WebSocketDisconnect
from fastapi.middleware.cors import CORSMiddleware
from datetime import datetime
import json
from database import get_db, init_db
from models import (
    PatientCreate, MedicalProfileUpdate, MedicineCreate,
    MedicineUpdate, NameUpdate, SimpleNameCreate,
    BatchReceive, VisitCreate, QueueCheckin, QueuePharmacyTransfer,
    FeeScheduleUpdate, ServiceCreate, ServiceRateUpdate, InvoiceCreate,
    ClinicSettingsUpdate
)

app = FastAPI(title="OmniClinic EMR Local Server", version="2.4.0")

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

# ==========================================
# REAL-TIME WEBSOCKET CONNECTION MANAGER
# ==========================================
class ConnectionManager:
    def __init__(self):
        self.active_connections: list[WebSocket] = []

    async def connect(self, websocket: WebSocket):
        await websocket.accept()
        self.active_connections.append(websocket)

    def disconnect(self, websocket: WebSocket):
        if websocket in self.active_connections:
            self.active_connections.remove(websocket)

    async def broadcast(self, message: dict):
        for connection in list(self.active_connections):
            try:
                await connection.send_json(message)
            except Exception:
                self.disconnect(connection)

ws_manager = ConnectionManager()

@app.websocket("/ws/queue")
async def websocket_queue_endpoint(websocket: WebSocket):
    await ws_manager.connect(websocket)
    try:
        while True:
            # Keep-alive heartbeat ping from clients
            await websocket.receive_text()
    except WebSocketDisconnect:
        ws_manager.disconnect(websocket)

@app.on_event("startup")
def startup_event():
    init_db()

# ==========================================
# 1. REAL-TIME OPD QUEUE & PHARMACY PIPELINE
# ==========================================
@app.post("/api/queue/checkin")
async def checkin_patient_to_queue(data: QueueCheckin):
    conn = get_db()
    cursor = conn.cursor()
    today_str = datetime.now().strftime("%Y-%m-%d")
    now_iso = datetime.now().isoformat()

    # 1. Fetch patient demographics
    patient = cursor.execute("SELECT * FROM patients WHERE id = ?", (data.patient_id,)).fetchone()
    if not patient:
        conn.close()
        raise HTTPException(status_code=404, detail="Patient not found")

    # 2. Check if already waiting in today's active queue
    active_entry = cursor.execute("""
        SELECT * FROM clinic_queue 
        WHERE patient_id = ? AND queue_date = ? AND status IN ('WAITING', 'IN_CONSULTATION')
    """, (data.patient_id, today_str)).fetchone()

    if active_entry:
        conn.close()
        raise HTTPException(status_code=400, detail=f"Patient is already in today's queue as Token #{active_entry['token_number']}")

    # 3. Calculate next daily token number
    token_row = cursor.execute("""
        SELECT COALESCE(MAX(token_number), 0) + 1 AS next_token 
        FROM clinic_queue 
        WHERE queue_date = ?
    """, (today_str,)).fetchone()
    next_token = token_row["next_token"]

    # 4. Insert queue entry
    with conn:
        cursor.execute("""
            INSERT INTO clinic_queue (token_number, patient_id, patient_name, patient_mobile, patient_gender, patient_dob, status, check_in_time, queue_date)
            VALUES (?, ?, ?, ?, ?, ?, 'WAITING', ?, ?)
        """, (
            next_token, patient["id"], patient["full_name"], patient["mobile"],
            patient["gender"], patient["dob"], now_iso, today_str
        ))
        queue_id = cursor.lastrowid
    conn.close()

    # 5. Broadcast instant WebSocket event to Doctor PC
    await ws_manager.broadcast({"event": "QUEUE_UPDATED", "action": "CHECKIN", "token": next_token})

    return {
        "status": "success",
        "queueId": queue_id,
        "tokenNumber": next_token,
        "patientName": patient["full_name"]
    }

@app.get("/api/queue/today")
def get_today_queue():
    conn = get_db()
    today_str = datetime.now().strftime("%Y-%m-%d")

    # Fetch all queue entries for today with attached visit prescriptions and clinical data
    rows = conn.execute("""
        SELECT 
            q.*,
            v.prescriptions,
            v.chief_complaints,
            v.clinical_data
        FROM clinic_queue q
        LEFT JOIN visits v ON q.visit_id = v.id
        WHERE q.queue_date = ? AND q.status != 'CANCELLED'
        ORDER BY q.token_number ASC
    """, (today_str,)).fetchall()
    conn.close()

    result = []
    for r in rows:
        prescriptions = json.loads(r["prescriptions"]) if r["prescriptions"] else []
        clinical_data = json.loads(r["clinical_data"]) if r["clinical_data"] else {}
        result.append({
            "id": r["id"],
            "tokenNumber": r["token_number"],
            "patientId": r["patient_id"],
            "patientName": r["patient_name"],
            "patientMobile": r["patient_mobile"],
            "patientGender": r["patient_gender"],
            "patientDob": r["patient_dob"],
            "status": r["status"],
            "checkInTime": r["check_in_time"],
            "visitId": r["visit_id"],
            "prescriptions": prescriptions,
            "chiefComplaints": r["chief_complaints"] or "",
            "clinicalData": clinical_data
        })
    return result

@app.put("/api/queue/{queue_id}/call")
async def call_patient(queue_id: int):
    conn = get_db()
    with conn:
        conn.execute("UPDATE clinic_queue SET status = 'IN_CONSULTATION' WHERE id = ?", (queue_id,))
    conn.close()
    await ws_manager.broadcast({"event": "QUEUE_UPDATED", "action": "CALLED", "queueId": queue_id})
    return {"status": "success"}

@app.put("/api/queue/{queue_id}/send-to-pharmacy")
async def send_to_pharmacy(queue_id: int, data: QueuePharmacyTransfer):
    conn = get_db()
    with conn:
        conn.execute("""
            UPDATE clinic_queue 
            SET status = 'PHARMACY_PENDING', visit_id = ? 
            WHERE id = ?
        """, (data.visit_id, queue_id))
    conn.close()
    await ws_manager.broadcast({"event": "QUEUE_UPDATED", "action": "PHARMACY_PENDING", "queueId": queue_id})
    return {"status": "success"}

@app.put("/api/queue/{queue_id}/complete")
async def complete_dispensing(queue_id: int):
    conn = get_db()
    with conn:
        conn.execute("UPDATE clinic_queue SET status = 'COMPLETED' WHERE id = ?", (queue_id,))
    conn.close()
    await ws_manager.broadcast({"event": "QUEUE_UPDATED", "action": "COMPLETED", "queueId": queue_id})
    return {"status": "success"}

@app.delete("/api/queue/{queue_id}")
async def cancel_queue_entry(queue_id: int):
    conn = get_db()
    with conn:
        conn.execute("UPDATE clinic_queue SET status = 'CANCELLED' WHERE id = ?", (queue_id,))
    conn.close()
    await ws_manager.broadcast({"event": "QUEUE_UPDATED", "action": "CANCELLED", "queueId": queue_id})
    return {"status": "success"}

# ==========================================
# 2. PATIENT DEMOGRAPHICS
# ==========================================
@app.get("/api/patients")
def get_patients():
    conn = get_db()
    rows = conn.execute("""
        SELECT 
            p.*, 
            COALESCE(pmp.blood_group, 'Unknown') AS blood_group
        FROM patients p
        LEFT JOIN patient_medical_profiles pmp ON p.id = pmp.patient_id
        ORDER BY p.created_at DESC
    """).fetchall()
    conn.close()
    return [dict(r) for r in rows]

@app.get("/api/patients/{patient_id}")
def get_patient_by_id(patient_id: str):
    conn = get_db()
    row = conn.execute("""
        SELECT 
            p.*, 
            COALESCE(pmp.blood_group, 'Unknown') AS blood_group
        FROM patients p
        LEFT JOIN patient_medical_profiles pmp ON p.id = pmp.patient_id
        WHERE p.id = ?
    """, (patient_id,)).fetchone()
    conn.close()
    if not row:
        raise HTTPException(status_code=404, detail="Patient not found")
    return dict(row)

@app.get("/api/patients/search")
def search_patients(q: str):
    clean_q = f"%{q.strip().lower()}%"
    conn = get_db()
    rows = conn.execute("""
        SELECT 
            p.*, 
            COALESCE(pmp.blood_group, 'Unknown') AS blood_group
        FROM patients p
        LEFT JOIN patient_medical_profiles pmp ON p.id = pmp.patient_id
        WHERE lower(p.id) LIKE ? OR lower(p.full_name) LIKE ? OR p.mobile LIKE ? OR p.dob LIKE ?
        ORDER BY p.created_at DESC LIMIT 10
    """, (clean_q, clean_q, clean_q, clean_q)).fetchall()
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
            INSERT INTO patient_medical_profiles (patient_id, blood_group, allergies_json, chronic_conditions_json, maintenance_meds_json, surgeries_json, implants, updated_at)
            VALUES (?, 'Unknown', '[]', '[]', '[]', '[]', 'None', ?)
        """, (patient_id, now))

    conn.close()
    return {"id": patient_id, **data.dict(), "blood_group": "Unknown", "created_at": now}

# ==========================================
# 3. DECOUPLED MEDICAL PASSPORT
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
            INSERT INTO patient_medical_profiles (patient_id, blood_group, allergies_json, chronic_conditions_json, maintenance_meds_json, surgeries_json, implants, updated_at)
            VALUES (?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(patient_id) DO UPDATE SET
                blood_group = excluded.blood_group,
                allergies_json = excluded.allergies_json,
                chronic_conditions_json = excluded.chronic_conditions_json,
                maintenance_meds_json = excluded.maintenance_meds_json,
                surgeries_json = excluded.surgeries_json,
                implants = excluded.implants,
                updated_at = excluded.updated_at
        """, (
            patient_id,
            data.blood_group,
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
# 4. MEDICINES, BATCHES & FEFO ENGINE
# ==========================================
@app.get("/api/medicines")
def get_medicines():
    conn = get_db()
    rows = conn.execute("""
        SELECT 
            m.id, m.brand_name, m.generic_name, m.category, m.unit_type, m.symptoms_json,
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
            "unitType": r["unit_type"] or "Tablets",
            "symptoms": json.loads(r["symptoms_json"]),
            "totalStock": int(r["total_stock"]),
            "activeSellingPrice": float(r["active_selling_price"] or 0.0),
            "earliestExpiry": r["earliest_expiry"]
        }
        for r in rows
    ]

@app.get("/api/inventory/batches/expiring")
def get_batches_by_expiry():
    conn = get_db()
    rows = conn.execute("""
        SELECT 
            b.id, b.medicine_id, b.batch_number, b.quantity_received, b.quantity_remaining,
            b.cost_price, b.selling_price, b.expiry_date, b.received_date,
            m.brand_name, m.generic_name, m.category,
            CAST((julianday(b.expiry_date) - julianday('now')) AS INTEGER) AS days_left
        FROM medicine_batches b
        JOIN medicines m ON b.medicine_id = m.id
        WHERE b.quantity_remaining > 0
        ORDER BY b.expiry_date ASC, b.id ASC;
    """).fetchall()
    conn.close()

    result = []
    for r in rows:
        days_left = r["days_left"]
        if days_left < 0:
            status = "EXPIRED"
        elif days_left <= 60:
            status = "EXPIRING_SOON"
        else:
            status = "HEALTHY"

        result.append({
            "id": r["id"],
            "medicineId": r["medicine_id"],
            "brandName": r["brand_name"],
            "genericName": r["generic_name"],
            "category": r["category"],
            "batchNumber": r["batch_number"],
            "quantityReceived": r["quantity_received"],
            "quantityRemaining": r["quantity_remaining"],
            "costPrice": float(r["cost_price"]),
            "sellingPrice": float(r["selling_price"]),
            "expiryDate": r["expiry_date"],
            "receivedDate": r["received_date"],
            "daysLeft": days_left,
            "status": status
        })
    return result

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
            INSERT INTO medicines (brand_name, generic_name, category, unit_type, symptoms_json)
            VALUES (?, ?, ?, ?, ?)
        """, (data.brand_name, data.generic_name, data.category, data.unit_type or 'Tablets', json.dumps(data.symptoms)))
        med_id = cursor.lastrowid

        cursor.execute("INSERT OR IGNORE INTO master_categories (name) VALUES (?)", (data.category.strip(),))
        if data.unit_type:
            cursor.execute("INSERT OR IGNORE INTO master_units (name) VALUES (?)", (data.unit_type.strip(),))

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

@app.put("/api/medicines/{medicine_id}")
def update_medicine(medicine_id: int, data: MedicineUpdate):
    conn = get_db()
    with conn:
        conn.execute("""
            UPDATE medicines
            SET brand_name = ?, generic_name = ?, category = ?, unit_type = ?, symptoms_json = ?
            WHERE id = ?
        """, (data.brand_name.strip(), data.generic_name.strip(), data.category.strip(), data.unit_type.strip(), json.dumps(data.symptoms), medicine_id))

        conn.execute("INSERT OR IGNORE INTO master_categories (name) VALUES (?)", (data.category.strip(),))
        conn.execute("INSERT OR IGNORE INTO master_units (name) VALUES (?)", (data.unit_type.strip(),))

        for s in data.symptoms:
            conn.execute("INSERT OR IGNORE INTO master_symptoms (name) VALUES (?)", (s.lower().strip(),))

    conn.close()
    return {"status": "success", "id": medicine_id}

@app.delete("/api/medicines/{medicine_id}")
def delete_medicine(medicine_id: int):
    conn = get_db()
    cursor = conn.cursor()

    dispensed_count = cursor.execute("""
        SELECT COUNT(*) FROM stock_transactions 
        WHERE medicine_id = ? AND transaction_type = 'DISPENSED'
    """, (medicine_id,)).fetchone()[0]

    if dispensed_count > 0:
        conn.close()
        raise HTTPException(
            status_code=400,
            detail="Cannot delete this medicine because it has historical patient prescription records. This protects patient medical files."
        )

    with conn:
        cursor.execute("DELETE FROM stock_transactions WHERE medicine_id = ?", (medicine_id,))
        cursor.execute("DELETE FROM medicine_batches WHERE medicine_id = ?", (medicine_id,))
        cursor.execute("DELETE FROM medicines WHERE id = ?", (medicine_id,))

    conn.close()
    return {"status": "success", "message": "Medicine deleted safely"}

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
# 5. CONSULTATION & FEFO DISPENSING
# ==========================================
@app.post("/api/visits")
def save_visit_and_dispense_fefo(data: VisitCreate):
    conn = get_db()
    cursor = conn.cursor()
    now = datetime.now().isoformat()
    visit_timestamp = data.visitDate if data.visitDate else now

    with conn:
        cursor.execute("""
            INSERT INTO visits (id, patient_id, visit_date, chief_complaints, clinical_data, prescriptions)
            VALUES (?, ?, ?, ?, ?, ?)
        """, (
            data.visitId,
            data.patientId,
            visit_timestamp,
            data.chiefComplaints,
            json.dumps(data.clinicalData),
            json.dumps([p.dict() for p in data.prescriptions])
        ))

        for item in data.prescriptions:
            if item.medicineId <= 0:
                continue

            quantity_to_deduct = item.durationDays * 2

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
    return {"status": "success", "visitId": data.visitId, "visitDate": visit_timestamp}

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

# ==========================================
# 6. CATEGORIES & UNITS MASTER MANAGEMENT
# ==========================================
@app.get("/api/categories")
def get_categories():
    conn = get_db()
    rows = conn.execute("SELECT name FROM master_categories ORDER BY name ASC").fetchall()
    conn.close()
    return [r["name"] for r in rows]

@app.post("/api/categories")
def add_category(data: SimpleNameCreate):
    name = data.name.strip()
    if not name:
        raise HTTPException(status_code=400, detail="Category name cannot be empty")
    conn = get_db()
    with conn:
        conn.execute("INSERT OR IGNORE INTO master_categories (name) VALUES (?)", (name,))
    conn.close()
    return {"status": "success", "name": name}

@app.put("/api/categories/{old_name}")
def rename_category(old_name: str, data: NameUpdate):
    new_name = data.new_name.strip()
    if not new_name:
        raise HTTPException(status_code=400, detail="New category name cannot be empty")
    conn = get_db()
    with conn:
        conn.execute("UPDATE master_categories SET name = ? WHERE name = ?", (new_name, old_name))
        conn.execute("UPDATE medicines SET category = ? WHERE category = ?", (new_name, old_name))
    conn.close()
    return {"status": "success", "old_name": old_name, "new_name": new_name}

@app.delete("/api/categories/{name}")
def delete_category(name: str):
    conn = get_db()
    cursor = conn.cursor()

    used_count = cursor.execute("SELECT COUNT(*) FROM medicines WHERE category = ?", (name,)).fetchone()[0]
    if used_count > 0:
        conn.close()
        raise HTTPException(
            status_code=400,
            detail=f"Cannot delete category '{name}' because it is assigned to {used_count} medicine(s). Reassign them first."
        )

    with conn:
        cursor.execute("DELETE FROM master_categories WHERE name = ?", (name,))
    conn.close()
    return {"status": "success", "message": f"Category '{name}' deleted"}

@app.get("/api/units")
def get_units():
    conn = get_db()
    rows = conn.execute("SELECT name FROM master_units ORDER BY name ASC").fetchall()
    conn.close()
    return [r["name"] for r in rows]

@app.post("/api/units")
def add_unit(data: SimpleNameCreate):
    name = data.name.strip()
    if not name:
        raise HTTPException(status_code=400, detail="Unit name cannot be empty")
    conn = get_db()
    with conn:
        conn.execute("INSERT OR IGNORE INTO master_units (name) VALUES (?)", (name,))
    conn.close()
    return {"status": "success", "name": name}

@app.put("/api/units/{old_name}")
def rename_unit(old_name: str, data: NameUpdate):
    new_name = data.new_name.strip()
    if not new_name:
        raise HTTPException(status_code=400, detail="New unit name cannot be empty")
    conn = get_db()
    with conn:
        conn.execute("UPDATE master_units SET name = ? WHERE name = ?", (new_name, old_name))
        conn.execute("UPDATE medicines SET unit_type = ? WHERE unit_type = ?", (new_name, old_name))
    conn.close()
    return {"status": "success", "old_name": old_name, "new_name": new_name}

@app.delete("/api/units/{name}")
def delete_unit(name: str):
    conn = get_db()
    cursor = conn.cursor()

    used_count = cursor.execute("SELECT COUNT(*) FROM medicines WHERE unit_type = ?", (name,)).fetchone()[0]
    if used_count > 0:
        conn.close()
        raise HTTPException(
            status_code=400,
            detail=f"Cannot delete unit '{name}' because it is assigned to {used_count} medicine(s). Reassign them first."
        )

    with conn:
        cursor.execute("DELETE FROM master_units WHERE name = ?", (name,))
    conn.close()
    return {"status": "success", "message": f"Unit '{name}' deleted"}

# ==========================================
# 7. FINANCIAL, BILLING & DAILY INCOME ENGINE
# ==========================================

# 1. Base Consultation Package Fee (Get active & append-only update)
@app.get("/api/billing/fee-schedule/active")
def get_active_consultation_fee():
    conn = get_db()
    row = conn.execute("""
        SELECT * FROM clinic_fee_schedules 
        WHERE effective_to IS NULL 
        ORDER BY id DESC LIMIT 1
    """).fetchone()
    conn.close()
    if not row:
        return {"fee_amount": 1500.00, "effective_from": datetime.now().isoformat()}
    return dict(row)

@app.post("/api/billing/fee-schedule")
def update_consultation_fee(data: FeeScheduleUpdate):
    conn = get_db()
    now = datetime.now().isoformat()
    with conn:
        # Close previous active rate
        conn.execute("UPDATE clinic_fee_schedules SET effective_to = ? WHERE effective_to IS NULL", (now,))
        # Append new rate
        conn.execute("""
            INSERT INTO clinic_fee_schedules (fee_amount, effective_from, effective_to, reason_for_change)
            VALUES (?, ?, NULL, ?)
        """, (data.fee_amount, now, data.reason_for_change))
    conn.close()
    return {"status": "success", "new_fee": data.fee_amount}

# Revision History for Base Consultation Fee Schedule
@app.get("/api/billing/fee-schedule/history")
def get_consultation_fee_history():
    conn = get_db()
    rows = conn.execute("""
        SELECT * FROM clinic_fee_schedules 
        ORDER BY id DESC
    """).fetchall()
    conn.close()
    return [dict(r) for r in rows]

# 2. Billable Services & Consumables (With Active Rates)
@app.get("/api/billing/services")
def get_billable_services():
    conn = get_db()
    rows = conn.execute("""
        SELECT 
            s.id, s.service_code, s.name, s.category,
            r.standard_price, r.effective_from
        FROM master_services s
        JOIN service_rate_history r ON s.id = r.service_id AND r.effective_to IS NULL
        ORDER BY s.name ASC
    """).fetchall()
    conn.close()
    return [dict(r) for r in rows]

@app.post("/api/billing/services")
def create_billable_service(data: ServiceCreate):
    conn = get_db()
    cursor = conn.cursor()
    now = datetime.now().isoformat()
    with conn:
        cursor.execute("""
            INSERT INTO master_services (service_code, name, category)
            VALUES (?, ?, ?)
        """, (data.service_code.strip().upper(), data.name.strip(), data.category.strip()))
        srv_id = cursor.lastrowid

        cursor.execute("""
            INSERT INTO service_rate_history (service_id, standard_price, effective_from, effective_to)
            VALUES (?, ?, ?, NULL)
        """, (srv_id, data.standard_price, now))
    conn.close()
    return {"status": "success", "service_id": srv_id}

@app.put("/api/billing/services/{service_id}/rate")
def update_service_rate(service_id: int, data: ServiceRateUpdate):
    conn = get_db()
    now = datetime.now().isoformat()
    with conn:
        conn.execute("UPDATE service_rate_history SET effective_to = ? WHERE service_id = ? AND effective_to IS NULL", (now, service_id))
        conn.execute("""
            INSERT INTO service_rate_history (service_id, standard_price, effective_from, effective_to)
            VALUES (?, ?, ?, NULL)
        """, (service_id, data.standard_price, now))
    conn.close()
    return {"status": "success", "service_id": service_id, "new_price": data.standard_price}

# Revision History for a Specific Billable Service Rate
@app.get("/api/billing/services/{service_id}/history")
def get_service_rate_history(service_id: int):
    conn = get_db()
    rows = conn.execute("""
        SELECT * FROM service_rate_history 
        WHERE service_id = ? 
        ORDER BY id DESC
    """, (service_id,)).fetchall()
    conn.close()
    return [dict(r) for r in rows]

# 3. Create Immutable Invoice (Collect payment & complete visit)
@app.post("/api/invoices")
async def create_invoice(data: InvoiceCreate):
    conn = get_db()
    cursor = conn.cursor()
    now = datetime.now().isoformat()
    today_str = datetime.now().strftime("%Y-%m-%d")

    cursor.execute("SELECT COUNT(*) FROM invoices WHERE invoice_date = ?", (today_str,))
    count = cursor.fetchone()[0] + 1
    invoice_id = f"INV-{today_str.replace('-', '')}-{count:03d}"

    services_total = sum(item.unit_price * item.quantity for item in data.items)
    subtotal = data.base_consultation_fee + services_total
    grand_total = max(0.0, subtotal - data.discount_amount)

    frozen_items_json = json.dumps([item.dict() for item in data.items])

    with conn:
        cursor.execute("""
            INSERT INTO invoices (
                id, queue_id, visit_id, patient_id, patient_name,
                base_consultation_fee, items_json, subtotal, discount_amount,
                grand_total, payment_method, created_at, invoice_date
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
        """, (
            invoice_id, data.queue_id, data.visit_id, data.patient_id, data.patient_name,
            data.base_consultation_fee, frozen_items_json, subtotal, data.discount_amount,
            grand_total, data.payment_method, now, today_str
        ))

        # Mark queue entry as COMPLETED if queue_id is provided
        if data.queue_id:
            cursor.execute("UPDATE clinic_queue SET status = 'COMPLETED' WHERE id = ?", (data.queue_id,))

    conn.close()

    # Real-time WebSocket broadcast so all connected PCs reflect the update
    await ws_manager.broadcast({"event": "QUEUE_UPDATED", "action": "INVOICE_PAID", "invoice_id": invoice_id})

    return {
        "status": "success",
        "invoice_id": invoice_id,
        "grand_total": grand_total,
        "payment_method": data.payment_method
    }

# 4. Daily Income Summary Reports
@app.get("/api/invoices/daily-summary")
def get_daily_income_summary(days: int = 30):
    conn = get_db()
    rows = conn.execute("""
        SELECT 
            invoice_date,
            COUNT(*) AS total_invoices,
            SUM(base_consultation_fee) AS total_consultation_revenue,
            SUM(subtotal - base_consultation_fee) AS total_procedures_revenue,
            SUM(discount_amount) AS total_discounts,
            SUM(grand_total) AS total_revenue,
            SUM(CASE WHEN payment_method = 'Cash' THEN grand_total ELSE 0 END) AS cash_revenue,
            SUM(CASE WHEN payment_method = 'Card' THEN grand_total ELSE 0 END) AS card_revenue,
            SUM(CASE WHEN payment_method = 'Online' THEN grand_total ELSE 0 END) AS online_revenue
        FROM invoices
        GROUP BY invoice_date
        ORDER BY invoice_date DESC
        LIMIT ?
    """, (days,)).fetchall()
    conn.close()
    return [dict(r) for r in rows]

# 5. Get Invoices for a Specific Date
@app.get("/api/invoices/by-date")
def get_invoices_by_date(date: str):
    conn = get_db()
    rows = conn.execute("""
        SELECT * FROM invoices 
        WHERE invoice_date = ? 
        ORDER BY created_at DESC
    """, (date,)).fetchall()
    conn.close()

    result = []
    for r in rows:
        d = dict(r)
        d["items"] = json.loads(d["items_json"])
        result.append(d)
    return result

@app.get("/api/invoices/{invoice_id}")
def get_single_invoice(invoice_id: str):
    conn = get_db()
    row = conn.execute("SELECT * FROM invoices WHERE id = ?", (invoice_id,)).fetchone()
    conn.close()
    if not row:
        raise HTTPException(status_code=404, detail="Invoice not found")
    d = dict(row)
    d["items"] = json.loads(d["items_json"])
    return d

# ==========================================
# 8. CLINIC & DOCTOR PROFILE SETTINGS
# ==========================================
@app.get("/api/settings/clinic")
def get_clinic_settings():
    conn = get_db()
    row = conn.execute("SELECT * FROM clinic_settings WHERE id = 1").fetchone()
    conn.close()
    if not row:
        return {
            "clinic_name": "OmniClinic Medical Workstation",
            "clinic_address": "124 Healthcare Boulevard, Colombo • Tel: +94 11 234 5678",
            "clinic_phone": "+94 11 234 5678",
            "clinic_tagline": "Outpatient Medical Consultation File",
            "doctor_name": "Dr. Arthur Vance, MBBS, MD",
            "doctor_qualifications": "MBBS, MD (Internal Medicine)",
            "doctor_specialty": "Consultant Physician",
            "doctor_reg_number": "SLMC #948201"
        }
    return dict(row)

@app.put("/api/settings/clinic")
def update_clinic_settings(data: ClinicSettingsUpdate):
    conn = get_db()
    with conn:
        conn.execute("""
            INSERT INTO clinic_settings (
                id, clinic_name, clinic_address, clinic_phone, clinic_tagline,
                doctor_name, doctor_qualifications, doctor_specialty, doctor_reg_number
            ) VALUES (1, ?, ?, ?, ?, ?, ?, ?, ?)
            ON CONFLICT(id) DO UPDATE SET
                clinic_name = excluded.clinic_name,
                clinic_address = excluded.clinic_address,
                clinic_phone = excluded.clinic_phone,
                clinic_tagline = excluded.clinic_tagline,
                doctor_name = excluded.doctor_name,
                doctor_qualifications = excluded.doctor_qualifications,
                doctor_specialty = excluded.doctor_specialty,
                doctor_reg_number = excluded.doctor_reg_number
        """, (
            data.clinic_name.strip(),
            data.clinic_address.strip(),
            data.clinic_phone.strip(),
            data.clinic_tagline.strip() if data.clinic_tagline else "",
            data.doctor_name.strip(),
            data.doctor_qualifications.strip(),
            data.doctor_specialty.strip(),
            data.doctor_reg_number.strip()
        ))
    conn.close()
    return {"status": "success", "message": "Clinic settings updated successfully"}