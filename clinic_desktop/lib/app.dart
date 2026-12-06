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
import 'core/network/server_settings_dialog.dart';

class MainShellLayout extends ConsumerStatefulWidget {
  const MainShellLayout({super.key});

  @override
  ConsumerState<MainShellLayout> createState() => _MainShellLayoutState();
}

class _MainShellLayoutState extends ConsumerState<MainShellLayout> {
  int _activeNavIndex = 0; // 0 = Consultation, 1 = Patients, 2 = Inventory

  @override
  Widget build(BuildContext context) {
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
                _buildNavItem(0, FontAwesomeIcons.userDoctor, "Consultation"),
                _buildNavItem(1, FontAwesomeIcons.users, "Patients"),
                _buildNavItem(
                    2, FontAwesomeIcons.prescriptionBottleMedical, "Inventory"),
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
                                "Python API Server",
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                "Click to configure IP",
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
        // CONSULTATION TAB: Shows Patient Search Bar
        return const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            PatientSearchBar(),
            Row(
              children: [
                Icon(Icons.circle, size: 10, color: AppColors.success),
                SizedBox(width: 6),
                Text(
                  "Consultation Active",
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ],
        );

      case 1:
        // PATIENTS TAB: Shows clean directory title (no search bar here!)
        return const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                FaIcon(FontAwesomeIcons.users,
                    size: 16, color: AppColors.primary),
                SizedBox(width: 10),
                Text(
                  "Patient Directory & Records",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            Row(
              children: [
                Icon(Icons.folder_shared_outlined,
                    size: 16, color: AppColors.textMuted),
                SizedBox(width: 6),
                Text(
                  "Directory View",
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
              ],
            ),
          ],
        );

      case 2:
        // INVENTORY TAB: Shows pharmacy stock management title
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
                Text(
                  "Real-Time Stock Tracking",
                  style: TextStyle(fontSize: 12, color: AppColors.textMuted),
                ),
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
        return ListView(
          children: [
            const ActivePatientBanner(),
            if (activePatient != null)
              ConsultationView(
                patient: activePatient,
                onFinalized: () {
                  ref.read(activePatientProvider.notifier).state = null;
                },
              ),
          ],
        );
      case 1:
        return PatientsView(
          onStartConsultation: () {
            setState(() => _activeNavIndex = 0); // Switch to Consultation tab
          },
        );
      case 2:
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
