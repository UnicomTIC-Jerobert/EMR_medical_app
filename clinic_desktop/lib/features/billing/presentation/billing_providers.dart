// lib/features/billing/presentation/billing_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/billing_repository.dart';
import '../models/billing_models.dart';

final activeFeeProvider = FutureProvider<double>((ref) async {
  return ref.watch(billingRepositoryProvider).getActiveConsultationFee();
});

final billableServicesProvider =
    FutureProvider<List<BillableService>>((ref) async {
  return ref.watch(billingRepositoryProvider).getBillableServices();
});

final dailyIncomeSummaryProvider =
    FutureProvider<List<DailyIncomeSummary>>((ref) async {
  return ref.watch(billingRepositoryProvider).getDailyIncomeSummary();
});

final selectedDateInvoicesProvider =
    FutureProvider.family<List<Invoice>, String>((ref, date) async {
  return ref.watch(billingRepositoryProvider).getInvoicesByDate(date);
});
