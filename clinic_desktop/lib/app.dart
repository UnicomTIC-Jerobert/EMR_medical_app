// lib/app.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'core/theme/app_theme.dart';
import 'features/patients/presentation/patient_search_bar.dart';
import 'features/patients/presentation/active_patient_banner.dart';
import 'features/patients/presentation/patient_providers.dart';
import 'features/patients/presentation/patients_view.dart';
import 'features/consultation/presentation/consultation_view.dart';
import 'features/inventory/presentation/inventory_view.dart';
import 'features/queue/presentation/doctor_queue_board.dart';
import 'features/queue/presentation/pharmacy_counter_view.dart';
import 'features/queue/presentation/queue_providers.dart';
import 'core/network/server_settings_dialog.dart';

class MainShellLayout extends ConsumerStatefulWidget {
  const MainShellLayout({super.key});

  @override
  ConsumerState<MainShellLayout> createState() => _MainShellLayoutState();
}

class _MainShellLayoutState extends ConsumerState<MainShellLayout> {
  // 0 = Consultation, 1 = Patients & Check-in, 2 = Pharmacy Counter, 3 = Inventory
  int _activeNavIndex = 0;

  @override
  Widget build(BuildContext context) {
    // 1. Establish persistent real-time WebSocket connection to Python backend
    ref.watch(queueWebSocketProvider);

    final activePatient = ref.watch(activePatientProvider);

    return Scaffold(
      body: Row(
        children: [
          // 1. Sidebar
          Container(
            width: 240,
            color: AppColors.bgSidebar,
            child: Column(
              children: [
                // App Logo & Brand
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                  decoration: const BoxDecoration(
                    border:
                        Border(bottom: BorderSide(color: Color(0x1AFFFFFF))),
                  ),
                  child: const Row(
                    children: [
                      FaIcon(FontAwesomeIcons.heartPulse,
                          color: Color(0xFF38BDF8), size: 20),
                      SizedBox(width: 12),
                      Text(
                        "OmniClinic",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // 4 Dedicated Clinical OPD Tabs
                _buildNavItem(0, FontAwesomeIcons.userDoctor, "Consultation"),
                _buildNavItem(1, FontAwesomeIcons.users, "Patients & Check-in"),
                _buildNavItem(
                    2, FontAwesomeIcons.boxesPacking, "Pharmacy Counter"),
                _buildNavItem(
                    3, FontAwesomeIcons.prescriptionBottleMedical, "Inventory"),

                const Spacer(),

                // Interactive Server Connection Button at bottom of sidebar
                InkWell(
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (_) => const ServerSettingsDialog(),
                    );
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    margin: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0x0DFFFFFF),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0x1AFFFFFF)),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.circle, color: AppColors.success, size: 10),
                        SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "FastAPI + WebSockets",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                "Real-Time Connected",
                                style: TextStyle(
                                  color: AppColors.textLight,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(Icons.settings,
                            size: 14, color: AppColors.textLight),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 2. Main Content Canvas
          Expanded(
            child: Column(
              children: [
                // Contextual Top Header Bar
                Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  decoration: const BoxDecoration(
                    color: AppColors.bgSurface,
                    border: Border(bottom: BorderSide(color: AppColors.border)),
                  ),
                  child: _buildTopHeader(),
                ),

                // Canvas Area
                Expanded(
                  child: Container(
                    color: AppColors.bgApp,
                    padding: const EdgeInsets.all(24),
                    child: _buildActiveView(activePatient),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Dynamically changes the top bar based on active tab
  Widget _buildTopHeader() {
    switch (_activeNavIndex) {
      case 0:
        // CONSULTATION TAB (Doctor)
        return const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            PatientSearchBar(),
            Row(
              children: [
                Icon(Icons.circle, size: 10, color: AppColors.success),
                SizedBox(width: 6),
                Text("Doctor Workstation",
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ],
        );

      case 1:
        // PATIENTS TAB (Reception Check-in)
        return const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                FaIcon(FontAwesomeIcons.users,
                    size: 16, color: AppColors.primary),
                SizedBox(width: 10),
                Text(
                  "Patient Directory & OPD Check-in",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            Row(
              children: [
                Icon(Icons.badge_outlined,
                    size: 16, color: AppColors.textMuted),
                SizedBox(width: 6),
                Text("Reception Desk",
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ],
        );

      case 2:
        // PHARMACY COUNTER TAB (Dispensing & Collection)
        return const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                FaIcon(FontAwesomeIcons.boxesPacking,
                    size: 16, color: Color(0xFF7E22CE)),
                SizedBox(width: 10),
                Text(
                  "Pharmacy Collection Counter",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            Row(
              children: [
                Icon(Icons.verified_outlined,
                    size: 16, color: AppColors.textMuted),
                SizedBox(width: 6),
                Text("Dispensing & Billing",
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ],
        );

      case 3:
        // INVENTORY TAB (Stock Management)
        return const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                FaIcon(FontAwesomeIcons.prescriptionBottleMedical,
                    size: 16, color: AppColors.primary),
                SizedBox(width: 10),
                Text(
                  "Medicine & Pharmacy Stock",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            Row(
              children: [
                Icon(Icons.inventory_2_outlined,
                    size: 16, color: AppColors.textMuted),
                SizedBox(width: 6),
                Text("Real-Time Stock Tracking",
                    style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ],
        );

      default:
        return const SizedBox();
    }
  }

  Widget _buildActiveView(activePatient) {
    switch (_activeNavIndex) {
      case 0:
        // DOCTOR WORKSTATION:
        // If a patient is called into consultation, show their Form.
        // If doctor is waiting for the next patient, show the Live Queue Board directly!
        if (activePatient != null) {
          return ListView(
            children: [
              const ActivePatientBanner(),
              ConsultationView(
                patient: activePatient,
                onFinalized: () {
                  ref.read(activePatientProvider.notifier).state = null;
                },
              ),
            ],
          );
        } else {
          return ListView(
            children: const [
              DoctorQueueBoard(),
            ],
          );
        }

      case 1:
        // RECEPTION DESK: Patient directory with [+ Check In] button
        return PatientsView(
          onStartConsultation: () {
            setState(() => _activeNavIndex = 0);
          },
        );

      case 2:
        // PHARMACY COLLECTION COUNTER: Review meds & dispense
        return const PharmacyCounterView();

      case 3:
        // INVENTORY: Catalog & Expiry Tracker
        return const InventoryView();

      default:
        return const SizedBox();
    }
  }

  Widget _buildNavItem(int index, IconData icon, String label) {
    final bool isActive = _activeNavIndex == index;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      child: InkWell(
        onTap: () => setState(() => _activeNavIndex = index),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isActive ? AppColors.primary : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            children: [
              FaIcon(
                icon,
                size: 16,
                color: isActive ? Colors.white : AppColors.textLight,
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  color: isActive ? Colors.white : AppColors.textLight,
                  fontSize: 13.5,
                  fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
