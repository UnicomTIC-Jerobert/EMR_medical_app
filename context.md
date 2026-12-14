## AI Studio

### Verification & Analysis

**Yes, your summary of the project’s evolution is 100% accurate:**
1. **Step 1:** Started with pure Flutter and mock in-memory repositories.
2. **Step 2:** Added embedded SQLite directly inside Flutter (`sqflite_common_ffi`).
3. **Step 3:** Separated into a decoupled **Flutter (Frontend) + Python FastAPI (Backend with SQLite WAL)** architecture for multi-PC LAN support.
4. **Step 4:** Injected all enterprise domain requirements (Decoupled Medical Passport, FEFO Pharmacy Batch Ledger, Outside Medicine prescribing, Real-time OPD Queue via WebSockets, Pharmacy Counter completed visits log, Dynamic Age calculation).

### Is the `CONTEXT.md` approach viable?
**Yes, it is the industry gold standard technique.** 

Omiting Steps 1 and 2 (which are now dead prototype code) will:
* Save over **250,000 tokens** immediately.
* Eliminate any risk of an AI getting confused by the old discarded SQLite-in-Flutter code.
* Give any fresh chat an **instant, high-fidelity technical specification** of your real system.

---

### Your Tailored `CONTEXT.md` File

Create a file named **`CONTEXT.md`** in the root of your project/repository and paste this exact content:

```markdown
# Project Context: OmniClinic Desktop EMR & OPD Workstation

> **Notice:** This repository contains no real patient data (PHI/PII) and no external secrets. All clinical payloads and test data are strictly synthetic.

---

## 1. Architecture & Tech Stack

* **Architecture Pattern:** Client-Server Local Area Network (LAN) architecture.
  * **Host Machine (Desktop PC):** Runs Python FastAPI backend + SQLite database (`clinic.db`) in WAL mode + Flutter UI.
  * **Client Machine (Laptop):** Runs Flutter UI connected over local Wi-Fi/LAN via configurable Host IP (`http://192.168.1.X:8000`).
* **Backend:** Python 3.10+, FastAPI, Uvicorn, native SQLite3 with Write-Ahead Logging (`PRAGMA journal_mode=WAL`), Pydantic v2 schemas, native WebSockets.
* **Frontend:** Flutter Desktop (Dart 3), Riverpod 2.x (State management), Dio (REST Client), `web_socket_channel` (Real-time push), `printing` & `pdf` (Vector PDF printing), FontAwesome icons.
* **Real-Time Engine:** FastAPI WebSocket broadcasting `{"event": "QUEUE_UPDATED"}` ➔ Flutter Riverpod invalidates cache for instant `< 50ms` UI sync across computers.

---

## 2. Repository Directory Structure

```text
clinic_project/
├── CONTEXT.md                       # Living project documentation
├── server/                          # Python FastAPI Backend
│   ├── clinic.db                    # Persistent SQLite Database (WAL mode)
│   ├── database.py                  # Schema definition & initial seed data
│   ├── models.py                    # Pydantic request/response schemas
│   ├── main.py                      # FastAPI routes, WebSockets & FEFO engine
│   └── requirements.txt
└── clinic_desktop/                  # Flutter Desktop Frontend
    ├── pubspec.yaml
    └── lib/
        ├── main.dart                # App entry & window manager sizing
        ├── app.dart                 # MainShellLayout (4 dedicated clinical tabs)
        ├── core/
        │   ├── network/             # ApiClient (Dio) & ServerSettingsDialog
        │   └── theme/               # Clinical custom ThemeData & colors
        └── features/
            ├── patients/            # Demographics, Directory & Medical Passport
            │   ├── models/          # Patient (with auto-calculated age), MedicalProfile, AllergyItem
            │   ├── data/            # PatientRepository (REST calls to /api/patients)
            │   └── presentation/    # PatientsView, MedicalPassportDialog, ActivePatientBanner
            ├── consultation/        # Doctor Workstation
            │   ├── models/          # VisitRecord, ClinicalData, PrescriptionItem
            │   ├── data/            # VisitRepository (REST calls to /api/visits)
            │   └── presentation/    # ConsultationView, PrescriptionPdfDialog, PatientHistoryDialog
            ├── inventory/           # Pharmacy & FEFO Batch Ledger
            │   ├── models/          # Medicine, MedicineBatch
            │   ├── data/            # MedicineRepository (REST calls to /api/medicines)
            │   └── presentation/    # InventoryView, AddMedicineDialog, EditMedicineDialog,
            │                        # ReceiveBatchDialog, BatchHistoryDialog, ManageMastersDialog,
            │                        # SymptomChipPicker
            └── queue/               # Real-Time OPD Queue Pipeline
                ├── models/          # QueueItem
                ├── data/            # QueueRepository
                └── presentation/    # queue_providers.dart (WebSocket sync), DoctorQueueBoard,
                                     # PharmacyCounterView
```

---

## 3. Database Schema & Data Models

1. **`patients`**: Pure administrative demographics (`id`, `full_name`, `mobile`, `dob`, `gender`, `address`, `emergency_contact`, `created_at`). *Patient age is dynamically calculated from DOB in Dart.*
2. **`patient_medical_profiles`**: Decoupled longitudinal clinical data (`patient_id`, `blood_group`, `allergies_json` [Allergen, Severity: HIGH/MOD/MILD, Reaction], `chronic_conditions_json`, `maintenance_meds_json`, `surgeries_json`, `implants`, `updated_at`).
3. **`medicines`**: Master catalog (`id`, `brand_name`, `generic_name`, `category`, `unit_type`, `symptoms_json`).
4. **`medicine_batches`**: Physical lots (`id`, `medicine_id`, `batch_number`, `quantity_received`, `quantity_remaining`, `cost_price`, `selling_price`, `expiry_date`, `received_date`).
5. **`stock_transactions`**: Audit ledger (`id`, `medicine_id`, `batch_id`, `transaction_type`: INWARD/DISPENSED, `quantity`, `unit_price`, `reference_id`, `timestamp`).
6. **`visits`**: Consultations (`id`, `patient_id`, `visit_date`, `chief_complaints`, `clinical_data` JSON [vitals + dynamic custom fields], `prescriptions` JSON).
7. **`clinic_queue`**: Daily OPD traffic (`id`, `token_number`, `patient_id`, `patient_name`, `patient_mobile`, `patient_gender`, `patient_dob`, `status`: WAITING / IN_CONSULTATION / PHARMACY_PENDING / COMPLETED / CANCELLED, `check_in_time`, `queue_date`, `visit_id`).
8. **`master_categories`**, **`master_units`**, **`master_symptoms`**: Normalized, user-extensible dictionary tables.

---

## 4. Active API & WebSocket Endpoints

* **Queue & OPD Flow:**
  * `POST /api/queue/checkin` ➔ Check-in patient, issue daily Token #, broadcast WS event.
  * `GET /api/queue/today` ➔ Fetch today's queue & pharmacy collection list.
  * `PUT /api/queue/{id}/call` ➔ Doctor calls patient (`status = 'IN_CONSULTATION'`).
  * `PUT /api/queue/{id}/send-to-pharmacy` ➔ Attach `visit_id`, transition to `PHARMACY_PENDING`.
  * `PUT /api/queue/{id}/complete` ➔ Receptionist dispenses meds, transition to `COMPLETED`.
  * `DELETE /api/queue/{id}` ➔ Cancel queue entry.
  * `WebSocket /ws/queue` ➔ Real-time event broadcaster (`{"event": "QUEUE_UPDATED"}`).
* **Patients & Passports:**
  * `GET /api/patients`, `GET /api/patients/{id}`, `GET /api/patients/search?q=`, `POST /api/patients`
  * `GET /api/patients/{id}/medical-profile`, `PUT /api/patients/{id}/medical-profile`
* **Consultations & FEFO Dispensing:**
  * `POST /api/visits` ➔ Saves visit JSON, executes atomic FEFO stock deduction from earliest expiring batch, skips outside meds (`medicineId <= 0`).
  * `GET /api/patients/{id}/visits` ➔ Patient consultation history.
* **Pharmacy & Inventory:**
  * `GET /api/medicines`, `POST /api/medicines`, `PUT /api/medicines/{id}`, `DELETE /api/medicines/{id}` (Safe-delete guardrail: blocked if dispensed in past patient visits).
  * `GET /api/medicines/{id}/batches`, `POST /api/medicines/{id}/batches` (Inward batch restock).
  * `GET /api/inventory/batches/expiring` ➔ Batches sorted by `expiry_date ASC` with countdown days.
  * `GET`, `POST`, `PUT`, `DELETE` for `/api/categories` and `/api/units`.

---

## 5. Current Working State

* **Tabs Active in App:**
  1. **Consultation (Doctor):** Live Queue Board (`DoctorQueueBoard`), One-click Call Patient, Active Demographics & Medical Passport Banner, Dynamic NoSQL Vitals Grid, Dynamic Prescription Table (with Outside Pharmacy support), Backdatable Date Picker, Vector PDF print.
  2. **Patients (Reception):** Searchable Directory, Administrative Registration (with live calculated age preview), `[+ Check In]` token generation button.
  3. **Pharmacy Counter (Reception/Pharmacist):** Dual-tab view: `[Pending Dispensing]` (actionable counter queue) vs. `[Completed Visits Log]` (audit trail with reprint option).
  4. **Inventory (Pharmacy):** Two-tier responsive toolbar, Mode switcher (`[By Medicine]` vs. `[By Batch (Expiry Alert)]`), dynamic extensible categories/units, Edit & Safe-Delete guardrails.

---

## 6. Instructions for AI Assistant

1. Respect the established architecture: **Flutter Frontend ➔ Python FastAPI ➔ SQLite WAL**.
2. Never store real clinical data in client-side code; maintain synthetic models.
3. Output complete, runnable code **only for the specific files being created or modified**.
4. Preserve all clinical safety guardrails (FEFO dispensing, safe delete protections, decoupled medical passport).


## You

i generted the above document and i had deleted the initial development part from this chat that is the flutter development with mock repository , but from step2 (sqlite with flutter ) is preserved , so once again can you go throgh this and veify wheteher you understand the project flow and ready for our next step of task

---

## AI Studio

**Yes, I have thoroughly reviewed the flow and verify everything.**

### 🔍 Project Flow Verification & Current Baseline

1. **The Evolution:**
   * **Step 2 (Historical stepping stone):** We proved embedded SQLite in Flutter (`sqflite_common_ffi`).
   * **Step 3 (Current Production Architecture):** Decoupled into **Python FastAPI (`server/`)** + **Flutter Desktop (`clinic_desktop/`)** to safely support the client's multi-PC LAN setup (Desktop PC Host + Receptionist Laptop Client) with zero SQLite corruption.
   * **Step 4 (Enterprise Clinical Engine):** Injected the 3-stage OPD Queue (Tokens, WebSockets, Pharmacy Counter), FEFO Batch Ledger, Decoupled Medical Passport, Outside Medicine prescribing, and Edit/Delete safety guardrails.

2. **The Active Working State Right Now:**
   * **Backend:** Python FastAPI running on port `8000`, `clinic.db` with WAL mode, WebSocket at `/ws/queue`.
   * **Frontend:** Flutter Desktop connected via `Dio` and `web_socket_channel` with 4 operational tabs:
     1. **Consultation** (Doctor queue board, patient caller, date picker, prescription table with outside medicines, vector PDF printing).
     2. **Patients** (Reception directory, auto-calculated age, instant `Check In` token generator).
     3. **Pharmacy Counter** (Dual-tab: `Pending Dispensing` vs. `Completed Visits Log` with reprint action).
     4. **Inventory** (Dual-view: `By Medicine` vs. `By Batch Expiry Alert`, dynamic categories & units, Edit & Safe-Delete guardrails).

---

### 🚀 I am 100% ready for the next task!
Whenever you are ready, share the new requirement or adjustment, and we will engineer it!

---

## You

up to now we had covered all functional aspects of this project , but from client there are some other requirements
1. so from administrative point of view they need to see how much income they collected from each day , so then we can have history of all days and we can view past records as well
2. According to the current situation for patients visit they charge a fixed amount even they take much medicine from their stocks
3. rather extra charges are taken place for mask , nebulizer etc (so shall we capture this expense from patient in consultation view or have separate view [lets brainstrom it])

so first analyse whether this requirement is suite to our needs!!!

---

## AI Studio

This is a fantastic and natural evolution. You have already built the **Clinical** and **Operational** engines (demographics, medical passport, prescriptions, FEFO inventory, and real-time OPD queue). 

Now, the client is asking for the **Financial & Billing Engine**.

Here is an architectural analysis and brainstorm for each of the 3 points.

---

### 1. Analysis of Point 2: The Fixed Package Fee Model

* **The Reality:** Unlike commercial retail pharmacies that bill every single paracetamol pill individually, many outpatient clinics operate on a **"Consultation + Standard Medication Package Fee"** (e.g., a flat \$20 or Rs. 1500 per visit, which covers doctor consultation plus basic 3–5 day routine medicines from their dispensary).
* **Architectural Solution:**
  * Configure a **Default Consultation Package Fee** (e.g., \$20.00).
  * When a visit is finalized, the base bill defaults to this fixed package price.
  * The doctor or receptionist can adjust or apply a discount if the patient is indigent or a follow-up visit.

---

### 2. Brainstorming Point 3: Where to Capture Extra Consumables & Procedures? (Consultation vs. Reception)

> **Client question:** *"Rather extra charges are taken place for mask, nebulizer etc (so shall we capture this expense from patient in consultation view or have separate view [lets brainstorm it])"*

Let's evaluate the two workflows:

#### ❌ Option A: Solely at the Reception Counter
* If the doctor administers a **Nebulizer treatment** or a **Wound Dressing** inside the consultation room, the receptionist outside has no idea it happened unless someone shouts or writes it on a paper slip. This causes missed revenue.

#### ❌ Option B: Solely in the Consultation View
* Doctors hate acting as cashiers. Having the doctor take cash, calculate change, or ask for credit cards during medical examination breaks clinical focus.

####  Option C: The "Collaborative Clinical Billing" Pattern (Recommended)
This is the gold-standard workflow used in modern hospitals and clinics:
1. **Inside Doctor's Consultation Room:**
   * The doctor simply checks off clinical procedures/consumables performed in the room via quick one-click chips:
     * `[+ Nebulizer Treatment]`
     * `[+ Surgical Mask / PPE]`
     * `[+ Wound Dressing / Suture]`
     * `[+ Rapid Blood Sugar Test]`
   * The doctor does **not** handle money; they just tag what was done.
2. **At the Reception / Pharmacy Counter (Stage 3):**
   * When the patient walks to the counter to collect their medicines, the receptionist's screen automatically displays the **Complete Bill Summary**:
     * Fixed Consultation & Medicine Package: **\$20.00**
     * Nebulizer Treatment (ordered by Doctor): **\$10.00**
     * Surgical Mask: **\$2.00**
     * **Total Payable: \$32.00**
   * The receptionist selects Payment Mode (**Cash**, **Card**, **UPI/Online Transfer**), collects the payment, clicks **`[ Collect Payment, Dispense & Complete ]`**, and prints the invoice/prescription.

---

### 3. Analysis of Point 1: Daily Income History & Revenue Reports

To give clinic administrators complete financial visibility:
* **Invoice Ledger (`invoices` table in SQLite):** Every completed visit creates an immutable financial receipt (Invoice #, Date, Patient Name, Base Package Fee, Extra Charges Breakdown, Total Amount, Payment Method).
* **The "Daily Income & Financials" Dashboard (Admin View):**
  * **Today's Financial KPI Cards:**
    * 💵 *Today's Total Revenue*
    * 👥 *Patients Billed Today*
    * 💳 *Cash vs. Card vs. Online split*
  * **Historical Date Picker / Calendar:**
    * Admins can select any past date (e.g. *Yesterday*, *Last Monday*, or *April 14*) to view that day's financial closure.
    * A summary table showing every day's total collections and the list of invoices for that day.

---

### 4. Proposed Database Additions

```sql
-- 1. Master Billable Services & Consumables (Configurable standard rates)
CREATE TABLE IF NOT EXISTS master_services (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    name TEXT UNIQUE NOT NULL,      -- e.g. "Nebulization", "Surgical Mask", "Wound Dressing"
    standard_price REAL NOT NULL    -- e.g. 10.00, 2.00, 15.00
);

-- 2. Invoices / Financial Ledger
CREATE TABLE IF NOT EXISTS invoices (
    id TEXT PRIMARY KEY,            -- e.g. "INV-2026-0042"
    queue_id INTEGER,
    visit_id TEXT NOT NULL,
    patient_id TEXT NOT NULL,
    patient_name TEXT NOT NULL,
    base_consultation_fee REAL NOT NULL,
    extra_charges JSON NOT NULL,    -- [{"name": "Nebulization", "price": 10.00}, {"name": "Mask", "price": 2.00}]
    total_amount REAL NOT NULL,
    payment_method TEXT NOT NULL,   -- 'Cash', 'Card', 'Online'
    created_at TEXT NOT NULL,
    invoice_date TEXT NOT NULL      -- YYYY-MM-DD for fast daily reporting
);
```

---

### Summary & Verdict

These requirements are **100% suited to your application** and complete the product into a **full commercial clinic ERP**:
1. It supports the clinic's **flat-fee package model**.
2. It prevents lost revenue by letting the **doctor tag procedures** and the **receptionist collect payment**.
3. It gives the clinic owner a **daily financial ledger** with historical audit trails.

Does this collaborative billing and financial reporting workflow align with what you envision? If so, we can plan the implementation!

---

## You

before from your table design i found some logical bugs , in your design it uses update query to change the price for master services , but that price can be changed , even the default consultation fees also changed , so plz have the note in to that and reanalyse your proposal !!!

---

## AI Studio

You have hit on **the exact same financial accounting rule** that we applied to our Medicine Batch Ledger earlier. 

Just as mutating `medicines.unit_price` in-place breaks historical medicine sales, doing a naked `UPDATE` on **Standard Consultation Fees** and **Service Prices** causes two major accounting failures:
1. **Historical Distortion:** If the clinic raises the consultation package from \$20 to \$25 on July 1st, running a revenue report for March using a mutable master rate will retroactively alter past financial records.
2. **Loss of Audit Trail:** A clinic cannot answer auditor questions like: *"What was our nebulizer price in October 2025 versus January 2026, and on what exact date did we raise it?"*

Here is the re-analyzed, enterprise-grade architecture using **Temporal Effective-Dated Pricing Schedules** and **Immutable Invoice Snapshots**.

---

### 1. Architectural Solution: The "Effective-Dated Rate Schedule" Pattern

Instead of a single mutable row, we treat pricing as an **append-only timeline**. When a price changes, we close the previous rate's validity period and insert a new rate.

```
┌────────────────────────────────────────────────────────┐
│           clinic_fee_schedules (Package Fee)           │
│  - id                                                  │
│  - fee_amount (e.g., 20.00, then 25.00)                │
│  - effective_from (Timestamp)                          │
│  - effective_to (Timestamp, NULL = Currently Active)   │
│  - reason_for_change (e.g. "Annual revision 2026")     │
└────────────────────────────────────────────────────────┘

┌────────────────────────────────────────────────────────┐
│           master_services (Procedures / Consumables)   │
│  - id, service_code, service_name, category            │
└──────────────────────────┬─────────────────────────────┘
                           │ 1 to Many
                           ▼
┌────────────────────────────────────────────────────────┐
│           service_rate_history (Versioned Rates)       │
│  - id, service_id                                      │
│  - standard_price (e.g. 10.00, then 12.00)             │
│  - effective_from (Timestamp)                          │
│  - effective_to (Timestamp, NULL = Currently Active)   │
└────────────────────────────────────────────────────────┘
```

#### How querying active prices works:
* To get the current consultation fee or nebulizer price today:
  ```sql
  SELECT fee_amount FROM clinic_fee_schedules WHERE effective_to IS NULL;
  SELECT standard_price FROM service_rate_history WHERE service_id = ? AND effective_to IS NULL;
  ```
* To update a price to \$25.00:
  ```sql
  -- 1. Close current rate
  UPDATE clinic_fee_schedules SET effective_to = CURRENT_TIMESTAMP WHERE effective_to IS NULL;
  -- 2. Insert new rate (no past invoices are touched!)
  INSERT INTO clinic_fee_schedules (fee_amount, effective_from, effective_to, reason_for_change)
  VALUES (25.00, CURRENT_TIMESTAMP, NULL, 'Revision approved by management');
  ```

---

### 2. The Invoice Snapshot (Total Decoupling from Master Tables)

When an invoice is issued at the reception counter, it must **never depend on master table joins for historical values**. It must take a **frozen snapshot** of the exact prices, discounts, and line items at that precise millisecond.

```sql
┌─────────────────────────────────────────────────────────────────────────┐
│                           invoices (Immutable)                          │
├─────────────────────────────────────────────────────────────────────────┤
│ id: "INV-2026-0089"                                                     │
│ visit_id: "VISIT-98214"                                                 │
│ patient_id: "P-1001", patient_name: "Robert Chen"                       │
│ invoice_date: "2026-05-18", created_at: "2026-05-18T14:32:00"           │
│                                                                         │
│ -- SNAPSHOT OF BASE CONSULTATION PACKAGE                                │
│ base_consultation_fee: 20.00                                            │
│                                                                         │
│ -- SNAPSHOT OF EXTRA PROCEDURES & CONSUMABLES                           │
│ items_json: [                                                           │
│   {"service_name": "Nebulization", "unit_price": 10.00, "qty": 1},      │
│   {"service_name": "Surgical Mask", "unit_price": 2.00,  "qty": 1}      │
│ ]                                                                       │
│                                                                         │
│ subtotal: 32.00                                                         │
│ discount_amount: 2.00 (optional waiver / discount)                      │
│ grand_total: 30.00                                                      │
│ payment_method: "Cash" (Cash | Card | UPI/Online)                       │
└─────────────────────────────────────────────────────────────────────────┘
```
*Even if the clinic deletes the "Surgical Mask" service from the catalog in 2027, this invoice remains 100% intact, readable, and verifiable.*

---

### 3. Collaborative Workflow (Doctor ➔ Receptionist ➔ Ledger)

```
1. DOCTOR'S ROOM (ConsultationView):
   • Doctor examines patient.
   • Doctor taps "+ Add Procedure / Consumable" (e.g. selects "Nebulizer").
   • Doctor finishes visit ➔ System attaches ordered items to the visit payload.

2. RECEPTION COUNTER (PharmacyCounterView / Checkout):
   • Receptionist opens patient checkout.
   • Screen pulls active rate schedule:
       Base Consultation Package: $20.00 (editable if discounted)
       + Ordered by Doctor: Nebulizer ($10.00)
       + Counter Add-on: Surgical Mask ($2.00)
   • Receptionist enters Payment Method ("Cash", "Card", etc.).
   • Clicks "[ Collect $32.00 & Close Visit ]".

3. INVOICE GENERATION:
   • Python backend generates immutable invoice record in `invoices`.
   • Daily revenue ledger updates automatically.
```

---

### 4. Re-Engineered Database Schema

```sql
-- 1. Consultation Package Fee Rate Schedule (Versioned & Audited)
CREATE TABLE IF NOT EXISTS clinic_fee_schedules (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    fee_amount REAL NOT NULL,
    effective_from TEXT NOT NULL,
    effective_to TEXT,              -- NULL means active
    reason_for_change TEXT NOT NULL
);

-- 2. Master Billable Services / Consumables Catalog
CREATE TABLE IF NOT EXISTS master_services (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    service_code TEXT UNIQUE NOT NULL, -- e.g. "SRV-NEB", "SRV-MASK", "SRV-DRESS"
    name TEXT NOT NULL,
    category TEXT NOT NULL             -- e.g. "Procedure", "Consumable", "Diagnostic"
);

-- 3. Versioned Rate History for Services (No naked UPDATE)
CREATE TABLE IF NOT EXISTS service_rate_history (
    id INTEGER PRIMARY KEY AUTOINCREMENT,
    service_id INTEGER NOT NULL,
    standard_price REAL NOT NULL,
    effective_from TEXT NOT NULL,
    effective_to TEXT,              -- NULL means active
    FOREIGN KEY (service_id) REFERENCES master_services (id) ON DELETE CASCADE
);

-- 4. Immutable Invoice Financial Ledger
CREATE TABLE IF NOT EXISTS invoices (
    id TEXT PRIMARY KEY,            -- e.g. "INV-2026-0001"
    visit_id TEXT NOT NULL,
    patient_id TEXT NOT NULL,
    patient_name TEXT NOT NULL,
    base_consultation_fee REAL NOT NULL,
    items_json TEXT NOT NULL,       -- Frozen JSON array of ordered services/consumables
    subtotal REAL NOT NULL,
    discount_amount REAL NOT NULL DEFAULT 0.0,
    grand_total REAL NOT NULL,
    payment_method TEXT NOT NULL,   -- 'Cash', 'Card', 'Online'
    created_at TEXT NOT NULL,
    invoice_date TEXT NOT NULL,     -- YYYY-MM-DD for instant daily grouping
    FOREIGN KEY (patient_id) REFERENCES patients (id)
);
```

---

### 5. Benefits of this Re-analyzed Model

1. **Zero Naked `UPDATE`s on Money:** All price adjustments are append-only.
2. **Audit Proof:** You can reconstruct the exact pricing catalog of the clinic on any past date in history.
3. **Clinical Guardrails:** Doctors can order procedures without doing cashier work, while receptionists can apply discounts or fee waivers with a reason.
4. **Instant Daily Revenue Reports:** An administrator can query:
   ```sql
   SELECT invoice_date, COUNT(*) AS patients, SUM(grand_total) AS revenue 
   FROM invoices 
   GROUP BY invoice_date 
   ORDER BY invoice_date DESC;
   ```

Does this versioned, audit-proof pricing architecture address the logical concerns you noted? If you agree, we can begin implementing it!

---

## You

sure im ok with this implementation , lets begin implementing it!

---

## AI Studio

Let's begin by implementing the **Financial & Billing Engine** on the **Python Backend**.

---

### What We Are Building in Phase 1 (Backend):
1. **Database Schema (`server/database.py`):**
   * **`clinic_fee_schedules`**: Append-only rate history for the Base Consultation Package Fee (`effective_from`, `effective_to`).
   * **`master_services`** & **`service_rate_history`**: Billable procedures/consumables (*Nebulizer, Mask, Dressing, Blood Sugar*) with temporal, effective-dated price versioning (zero naked `UPDATE`s).
   * **`invoices`**: Immutable financial ledger capturing point-in-time pricing, patient info, payment methods (*Cash, Card, Online*), and daily accounting.
2. **Pydantic Models (`server/models.py`):**
   * Request/response schemas for invoices, versioned fee updates, and billing line items.
3. **API Endpoints (`server/main.py`):**
   * Fee schedule & versioned service rate endpoints.
   * `POST /api/invoices` (Generates frozen invoice and auto-completes queue visit).
   * `GET /api/invoices/daily-summary` (Aggregated daily financial reports for administrators).
   * `GET /api/invoices/by-date` (Historical invoice inspection for any past date).

---

### Step 1: Update `server/database.py`

Replace `server/database.py` with this updated code containing the new financial tables and initial seed rates:

```python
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
        # 1. Patients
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

        # 2. Medical Profiles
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

        # 3. Symptoms, Categories, Units
        conn.execute("CREATE TABLE IF NOT EXISTS master_symptoms (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT UNIQUE NOT NULL);")
        conn.execute("CREATE TABLE IF NOT EXISTS master_categories (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT UNIQUE NOT NULL);")
        conn.execute("CREATE TABLE IF NOT EXISTS master_units (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT UNIQUE NOT NULL);")

        # 4. Medicines Catalog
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

        try:
            conn.execute("ALTER TABLE medicines ADD COLUMN unit_type TEXT NOT NULL DEFAULT 'Tablets';")
        except sqlite3.OperationalError:
            pass

        # 5. Batches & Stock Transactions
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

        # 6. Visits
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

        # 7. Queue
        conn.execute("""
            CREATE TABLE IF NOT EXISTS clinic_queue (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                token_number INTEGER NOT NULL,
                patient_id TEXT NOT NULL,
                patient_name TEXT NOT NULL,
                patient_mobile TEXT NOT NULL,
                patient_gender TEXT NOT NULL,
                patient_dob TEXT NOT NULL,
                status TEXT NOT NULL,
                check_in_time TEXT NOT NULL,
                queue_date TEXT NOT NULL,
                visit_id TEXT,
                FOREIGN KEY (patient_id) REFERENCES patients (id)
            );
        """)

        # ==========================================
        # 8. FINANCIAL & BILLING ENGINE TABLES
        # ==========================================
        # Base Consultation Package Rate Schedule (Versioned & Audited)
        conn.execute("""
            CREATE TABLE IF NOT EXISTS clinic_fee_schedules (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                fee_amount REAL NOT NULL,
                effective_from TEXT NOT NULL,
                effective_to TEXT, -- NULL means currently active
                reason_for_change TEXT NOT NULL
            );
        """)

        # Master Services & Consumables Catalog (Nebulizer, Masks, Dressings)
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

    _seed_initial_data(conn)
    conn.close()

def _seed_initial_data(conn: sqlite3.Connection):
    cursor = conn.cursor()

    # 1. Master Categories
    initial_categories = [
        'Antibiotic', 'Antipyretic / Analgesic', 'Antacid / PPI',
        'Antihistamine', 'Antihypertensive', 'Antidiabetic', 'Vitamin / Supplement'
    ]
    for cat in initial_categories:
        cursor.execute("INSERT OR IGNORE INTO master_categories (name) VALUES (?)", (cat,))

    # 2. Master Packaging Units
    initial_units = ['Tablets', 'Capsules', 'Bottles', 'Boxes', 'Vials', 'Ampoules', 'Tubes', 'Sachets']
    for unit in initial_units:
        cursor.execute("INSERT OR IGNORE INTO master_units (name) VALUES (?)", (unit,))

    # 3. Master Symptoms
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

    # 4. Seed Default Consultation Fee Schedule ($20.00 base package)
    cursor.execute("SELECT COUNT(*) FROM clinic_fee_schedules")
    if cursor.fetchone()[0] == 0:
        now = datetime.now().isoformat()
        cursor.execute("""
            INSERT INTO clinic_fee_schedules (fee_amount, effective_from, effective_to, reason_for_change)
            VALUES (20.00, ?, NULL, 'Initial clinic fee schedule')
        """, (now,))

    # 5. Seed Master Services & Initial Versioned Rates
    cursor.execute("SELECT COUNT(*) FROM master_services")
    if cursor.fetchone()[0] == 0:
        now = datetime.now().isoformat()
        default_services = [
            ("SRV-NEB", "Nebulization Treatment", "Procedure", 10.00),
            ("SRV-MASK", "Surgical Mask / PPE", "Consumable", 2.00),
            ("SRV-DRESS", "Wound Dressing / Bandage", "Procedure", 15.00),
            ("SRV-GLUCOSE", "Random Blood Sugar Test", "Diagnostic", 5.00),
            ("SRV-INJ", "Intramuscular Injection", "Procedure", 5.00),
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

    # 6. Sample Patients & Medicines
    cursor.execute("SELECT COUNT(*) FROM patients")
    if cursor.fetchone()[0] == 0:
        now = datetime.now().isoformat()
        cursor.execute("""
            INSERT INTO patients (id, full_name, mobile, dob, gender, address, emergency_contact, created_at)
            VALUES ('P-1001', 'Robert Chen', '9876543210', '1985-06-14', 'Male', '42 Elm Street', 'Linda (+1 555-0192)', ?)
        """, (now,))
        cursor.execute("""
            INSERT INTO patient_medical_profiles (patient_id, blood_group, allergies_json, chronic_conditions_json, maintenance_meds_json, surgeries_json, implants, updated_at)
            VALUES ('P-1001', 'O+', '[]', '["Hypertension"]', '["Amlodipine 5mg"]', '[]', 'None', ?)
        """, (now,))

        cursor.execute("""
            INSERT INTO patients (id, full_name, mobile, dob, gender, address, emergency_contact, created_at)
            VALUES ('P-1002', 'Sarah Jenkins', '9845123456', '1992-11-23', 'Female', '109 Baker Ave', 'Mark (+1 555-0144)', ?)
        """, (now,))
        cursor.execute("""
            INSERT INTO patient_medical_profiles (patient_id, blood_group, allergies_json, chronic_conditions_json, maintenance_meds_json, surgeries_json, implants, updated_at)
            VALUES ('P-1002', 'A+', '[]', '["Bronchial Asthma"]', '[]', '[]', 'None', ?)
        """, (now,))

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
```

---

### Step 2: Update `server/models.py`

Add billing and financial report schemas to `server/models.py`:

```python
# In server/models.py:
from pydantic import BaseModel
from typing import List, Optional, Dict, Any

class SimpleNameCreate(BaseModel):
    name: str

class NameUpdate(BaseModel):
    new_name: str

class PatientCreate(BaseModel):
    full_name: str
    mobile: str
    dob: str
    gender: str
    address: Optional[str] = None
    emergency_contact: Optional[str] = None

class AllergyItem(BaseModel):
    allergen: str
    severity: str
    reaction: str

class MedicalProfileUpdate(BaseModel):
    blood_group: str
    allergies: List[AllergyItem]
    chronic_conditions: List[str]
    maintenance_meds: List[str]
    surgeries: List[str]
    implants: str

class MedicineCreate(BaseModel):
    brand_name: str
    generic_name: str
    category: str
    unit_type: Optional[str] = 'Tablets'
    symptoms: List[str]
    initial_batch_number: Optional[str] = None
    initial_quantity: Optional[int] = None
    cost_price: Optional[float] = None
    selling_price: Optional[float] = None
    expiry_date: Optional[str] = None

class MedicineUpdate(BaseModel):
    brand_name: str
    generic_name: str
    category: str
    unit_type: str
    symptoms: List[str]

class BatchReceive(BaseModel):
    batch_number: str
    quantity: int
    cost_price: float
    selling_price: float
    expiry_date: str

class PrescriptionItem(BaseModel):
    id: str
    medicineId: int
    medicineName: str
    dosage: str
    frequency: str
    durationDays: int
    instructions: str

class VisitCreate(BaseModel):
    visitId: str
    patientId: str
    visitDate: Optional[str] = None
    chiefComplaints: str
    clinicalData: Dict[str, Any]
    prescriptions: List[PrescriptionItem]

class QueueCheckin(BaseModel):
    patient_id: str

class QueuePharmacyTransfer(BaseModel):
    visit_id: str

# ==========================================
# NEW: BILLING & FINANCIAL REPORT SCHEMAS
# ==========================================
class FeeScheduleUpdate(BaseModel):
    fee_amount: float
    reason_for_change: str

class ServiceCreate(BaseModel):
    service_code: str
    name: str
    category: str
    standard_price: float

class ServiceRateUpdate(BaseModel):
    standard_price: float

class InvoiceItem(BaseModel):
    service_id: Optional[int] = None
    service_name: str
    unit_price: float
    quantity: int = 1

class InvoiceCreate(BaseModel):
    queue_id: Optional[int] = None
    visit_id: str
    patient_id: str
    patient_name: str
    base_consultation_fee: float
    items: List[InvoiceItem] = []
    discount_amount: float = 0.0
    payment_method: str = "Cash" # 'Cash', 'Card', 'Online'
```

---

### Step 3: Add Billing & Daily Revenue Endpoints to `server/main.py`

Add these endpoints to `server/main.py`:

```python
# Add inside server/main.py:
from models import (
    FeeScheduleUpdate, ServiceCreate, ServiceRateUpdate,
    InvoiceCreate, InvoiceItem
)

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
        return {"fee_amount": 20.00, "effective_from": datetime.now().isoformat()}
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

# 3. Create Immutable Invoice (Checkout at Pharmacy Counter)
@app.post("/api/invoices")
async def create_invoice(data: InvoiceCreate):
    conn = get_db()
    cursor = conn.cursor()
    now = datetime.now().isoformat()
    today_str = datetime.now().strftime("%Y-%m-%d")

    # Generate sequential Invoice ID for today: INV-YYYYMMDD-001
    cursor.execute("SELECT COUNT(*) FROM invoices WHERE invoice_date = ?", (today_str,))
    count = cursor.fetchone()[0] + 1
    invoice_id = f"INV-{today_str.replace('-', '')}-{count:03d}"

    # Calculate Subtotal & Grand Total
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

        # Close the queue entry if attached
        if data.queue_id:
            cursor.execute("UPDATE clinic_queue SET status = 'COMPLETED' WHERE id = ?", (data.queue_id,))

    conn.close()

    # Broadcast WebSocket event so receptionist & doctor screens update in real time
    await ws_manager.broadcast({"event": "QUEUE_UPDATED", "action": "INVOICE_PAID", "invoice_id": invoice_id})

    return {
        "status": "success",
        "invoice_id": invoice_id,
        "grand_total": grand_total,
        "payment_method": data.payment_method
    }

# 4. Daily Income & Financial Summary Reports (For Admin Dashboard)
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

# 5. Get Invoices for a Specific Date (Drill-down)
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
```

---

### Verification
Save the files. The Python backend will reload automatically.
Visit:
👉 **`http://localhost:8000/docs`**

You will now see:
* **`GET /api/billing/fee-schedule/active`** & **`POST /api/billing/fee-schedule`**
* **`GET /api/billing/services`** & **`POST /api/billing/services`**
* **`POST /api/invoices`**
* **`GET /api/invoices/daily-summary`**
* **`GET /api/invoices/by-date`**

When you have checked this, let me know,

---