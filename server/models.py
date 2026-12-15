# server/models.py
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

# ==========================================
# CLINICAL OPD QUEUE MODELS
# ==========================================
class QueueCheckin(BaseModel):
    patient_id: str

class QueuePharmacyTransfer(BaseModel):
    visit_id: str

# ==========================================
# FINANCIAL & BILLING MODELS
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

# ==========================================
# CLINIC & DOCTOR PROFILE SETTINGS
# ==========================================
class ClinicSettingsUpdate(BaseModel):
    clinic_name: str
    clinic_address: str
    clinic_phone: str
    clinic_tagline: Optional[str] = ""
    doctor_name: str
    doctor_qualifications: str
    doctor_specialty: str
    doctor_reg_number: str