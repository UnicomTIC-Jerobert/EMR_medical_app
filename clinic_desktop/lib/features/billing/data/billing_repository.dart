// lib/features/billing/data/billing_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/billing_models.dart';

final billingRepositoryProvider = Provider<BillingRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return BillingRepository(client);
});

class BillingRepository {
  final ApiClient _client;

  BillingRepository(this._client);

  /// Fetches the currently active base consultation package fee (in LKR)
  Future<double> getActiveConsultationFee() async {
    final res = await _client.dio.get('/api/billing/fee-schedule/active');
    return (res.data['fee_amount'] as num?)?.toDouble() ?? 1500.0;
  }

  /// Appends a new versioned consultation package rate schedule
  Future<void> updateConsultationFee(double newFee, String reason) async {
    await _client.dio.post('/api/billing/fee-schedule', data: {
      'fee_amount': newFee,
      'reason_for_change': reason,
    });
  }

  /// Fetches the audit-proof revision history for the consultation fee schedule
  Future<List<Map<String, dynamic>>> getConsultationFeeHistory() async {
    final res = await _client.dio.get('/api/billing/fee-schedule/history');
    return List<Map<String, dynamic>>.from(res.data);
  }

  /// Fetches all active billable procedures, consumables, and diagnostics
  Future<List<BillableService>> getBillableServices() async {
    final res = await _client.dio.get('/api/billing/services');
    final list = res.data as List;
    return list.map((e) => BillableService.fromJson(e)).toList();
  }

  /// Registers a new billable service with initial standard rate
  Future<void> createBillableService(
      String code, String name, String category, double price) async {
    await _client.dio.post('/api/billing/services', data: {
      'service_code': code,
      'name': name,
      'category': category,
      'standard_price': price,
    });
  }

  /// Appends a new versioned rate for a specific service without altering past invoices
  Future<void> updateServiceRate(int serviceId, double newPrice) async {
    await _client.dio.put('/api/billing/services/$serviceId/rate', data: {
      'standard_price': newPrice,
    });
  }

  /// Fetches the complete price revision history for a specific billable service
  Future<List<Map<String, dynamic>>> getServiceRateHistory(
      int serviceId) async {
    final res =
        await _client.dio.get('/api/billing/services/$serviceId/history');
    return List<Map<String, dynamic>>.from(res.data);
  }

  /// Generates an immutable invoice snapshot upon checkout at the counter
  Future<Map<String, dynamic>> createInvoice({
    int? queueId,
    required String visitId,
    required String patientId,
    required String patientName,
    required double baseFee,
    required List<InvoiceItem> items,
    required double discount,
    required String paymentMethod,
  }) async {
    final res = await _client.dio.post('/api/invoices', data: {
      'queue_id': queueId,
      'visit_id': visitId,
      'patient_id': patientId,
      'patient_name': patientName,
      'base_consultation_fee': baseFee,
      'items': items.map((i) => i.toJson()).toList(),
      'discount_amount': discount,
      'payment_method': paymentMethod,
    });
    return res.data;
  }

  /// Aggregates daily collections and financial closures for the financial ledger
  Future<List<DailyIncomeSummary>> getDailyIncomeSummary(
      {int days = 30}) async {
    final res = await _client.dio
        .get('/api/invoices/daily-summary', queryParameters: {'days': days});
    final list = res.data as List;
    return list.map((e) => DailyIncomeSummary.fromJson(e)).toList();
  }

  /// Retrieves all itemized invoices recorded for a specific date (YYYY-MM-DD)
  Future<List<Invoice>> getInvoicesByDate(String yyyyMmDd) async {
    final res = await _client.dio
        .get('/api/invoices/by-date', queryParameters: {'date': yyyyMmDd});
    final list = res.data as List;
    return list.map((e) => Invoice.fromJson(e)).toList();
  }
}
