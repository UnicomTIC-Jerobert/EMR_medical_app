// lib/features/queue/presentation/doctor_queue_board.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../patients/data/patient_repository.dart';
import '../../patients/models/patient.dart';
import '../../patients/presentation/patient_providers.dart';
import '../data/queue_repository.dart';
import 'queue_providers.dart';

class DoctorQueueBoard extends ConsumerStatefulWidget {
  const DoctorQueueBoard({super.key});

  @override
  ConsumerState<DoctorQueueBoard> createState() => _DoctorQueueBoardState();
}

class _DoctorQueueBoardState extends ConsumerState<DoctorQueueBoard> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    // Safety auto-poll every 3 seconds alongside WebSockets
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      ref.invalidate(todayQueueProvider);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final queueAsync = ref.watch(todayQueueProvider);

    return queueAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(40.0),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, stack) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            children: [
              const Icon(Icons.error_outline,
                  color: AppColors.danger, size: 36),
              const SizedBox(height: 10),
              Text("Error loading queue: $e",
                  style: const TextStyle(color: AppColors.danger)),
              const SizedBox(height: 10),
              ElevatedButton.icon(
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text("Retry"),
                onPressed: () => ref.refresh(todayQueueProvider),
              ),
            ],
          ),
        ),
      ),
      data: (items) {
        final waitingList = items.where((i) => i.isWaiting).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Status Bar
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.bgSurface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.border),
                boxShadow: const [
                  BoxShadow(
                      color: Color(0x0A000000),
                      blurRadius: 4,
                      offset: Offset(0, 2))
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      const FaIcon(FontAwesomeIcons.clipboardUser,
                          color: AppColors.primary, size: 20),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text("Today's Outpatient Consultation Queue",
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w700)),
                          Text(
                              "${waitingList.length} patient(s) waiting in reception line",
                              style: const TextStyle(
                                  fontSize: 12.5, color: AppColors.textMuted)),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      OutlinedButton.icon(
                        icon: const Icon(Icons.refresh, size: 16),
                        label: const Text("Refresh Queue"),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 8),
                          textStyle: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        onPressed: () => ref.refresh(todayQueueProvider),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.successBg,
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(color: const Color(0xFFA7F3D0)),
                        ),
                        child: const Row(
                          children: [
                            Icon(Icons.bolt,
                                size: 14, color: AppColors.success),
                            SizedBox(width: 4),
                            Text("Live Real-Time Sync",
                                style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.success)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Queue Cards List
            if (waitingList.isEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(60),
                decoration: BoxDecoration(
                  color: AppColors.bgSurface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.border),
                ),
                child: const Column(
                  children: [
                    FaIcon(FontAwesomeIcons.circleCheck,
                        size: 42, color: AppColors.success),
                    SizedBox(height: 14),
                    Text("Queue is Empty",
                        style: TextStyle(
                            fontSize: 17, fontWeight: FontWeight.bold)),
                    SizedBox(height: 4),
                    Text(
                        "No patients currently waiting. When reception checks in a patient, they will appear here instantly.",
                        style: TextStyle(
                            color: AppColors.textMuted, fontSize: 13)),
                  ],
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: waitingList.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final item = waitingList[index];
                  final timeFormatted =
                      DateFormat('hh:mm a').format(item.checkInTime);

                  return Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                    decoration: BoxDecoration(
                      color: AppColors.bgSurface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: AppColors.border),
                      boxShadow: const [
                        BoxShadow(
                            color: Color(0x0A000000),
                            blurRadius: 4,
                            offset: Offset(0, 2))
                      ],
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Left: Token Circle & Demographics
                        Row(
                          children: [
                            Container(
                              width: 54,
                              height: 54,
                              decoration: BoxDecoration(
                                color: AppColors.primaryLight,
                                borderRadius: BorderRadius.circular(8),
                                border:
                                    Border.all(color: const Color(0xFFBFDBFE)),
                              ),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text("TOKEN",
                                      style: TextStyle(
                                          fontSize: 9,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary)),
                                  Text("#${item.tokenNumber}",
                                      style: const TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.primary)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 16),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(item.patientName,
                                        style: const TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(width: 8),
                                    Text(
                                        "(${item.patientGender}, ${item.age} yrs)",
                                        style: const TextStyle(
                                            fontSize: 12.5,
                                            color: AppColors.textMuted)),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    Text("ID: ${item.patientId}",
                                        style: const TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600)),
                                    const SizedBox(width: 14),
                                    Text("Mobile: ${item.patientMobile}",
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted)),
                                    const SizedBox(width: 14),
                                    const Icon(Icons.access_time,
                                        size: 12, color: AppColors.textMuted),
                                    const SizedBox(width: 4),
                                    Text("Arrived: $timeFormatted",
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textMuted)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),

                        // Right: [Call Patient] Action (With Fail-Safe Instant Activation)
                        ElevatedButton.icon(
                          icon: const FaIcon(FontAwesomeIcons.stethoscope,
                              size: 13),
                          label:
                              const Text("Call Patient / Start Consultation"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 18, vertical: 12),
                            textStyle: const TextStyle(
                                fontSize: 13, fontWeight: FontWeight.w700),
                          ),
                          onPressed: () async {
                            // 1. Mark as IN_CONSULTATION on backend
                            await ref
                                .read(queueRepositoryProvider)
                                .callPatient(item.id);

                            // 2. Fetch full patient details (with fail-safe fallback)
                            Patient? patient = await ref
                                .read(patientRepositoryProvider)
                                .getPatientById(item.patientId);

                            patient ??= Patient(
                              id: item.patientId,
                              fullName: item.patientName,
                              mobile: item.patientMobile,
                              dob: item.patientDob,
                              gender: item.patientGender,
                              createdAt: DateTime.now(),
                            );

                            // 3. Set active patient & active queue token
                            ref
                                .read(activeConsultationQueueItemProvider
                                    .notifier)
                                .state = item;
                            ref.read(activePatientProvider.notifier).state =
                                patient;
                          },
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
