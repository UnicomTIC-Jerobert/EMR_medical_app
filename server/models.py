# server/models.py
from pydantic import BaseModel
from typing import List, Optional, Dict, Any

# Administrative Patient
class PatientCreate(BaseModel):
    full_name: str
    mobile: str
    dob: str
    gender: str
    address: Optional[str] = None
    emergency_contact: Optional[str] = None
    initial_blood_group: Optional[str] = 'Unknown'

# Decoupled Clinical Profile
class AllergyItem(BaseModel):
    allergen: str
    severity: str
    reaction: str

class MedicalProfileUpdate(BaseModel):
    blood_group: str
    is_pregnant: bool
    allergies: List[AllergyItem]
    chronic_conditions: List[str]
    maintenance_meds: List[str]
    surgeries: List[str]
    implants: str

# Medicine & Batches
class MedicineCreate(BaseModel):
    brand_name: str
    generic_name: str
    category: str
    symptoms: List[str]
    initial_batch_number: Optional[str] = None
    initial_quantity: Optional[int] = None
    cost_price: Optional[float] = None
    selling_price: Optional[float] = None
    expiry_date: Optional[str] = None

class BatchReceive(BaseModel):
    batch_number: str
    quantity: int
    cost_price: float
    selling_price: float
    expiry_date: str

# Consultation & Prescriptions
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
    chiefComplaints: str
    clinicalData: Dict[str, Any]
    prescriptions: List[PrescriptionItem]