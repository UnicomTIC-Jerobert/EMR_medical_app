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

  Future<double> getActiveConsultationFee() async {
    final res = await _client.dio.get('/api/billing/fee-schedule/active');
    return (res.data['fee_amount'] as num?)?.toDouble() ?? 20.0;
  }

  Future<void> updateConsultationFee(double newFee, String reason) async {
    await _client.dio.post('/api/billing/fee-schedule', data: {
      'fee_amount': newFee,
      'reason_for_change': reason,
    });
  }

  Future<List<BillableService>> getBillableServices() async {
    final res = await _client.dio.get('/api/billing/services');
    final list = res.data as List;
    return list.map((e) => BillableService.fromJson(e)).toList();
  }

  Future<void> createBillableService(
      String code, String name, String category, double price) async {
    await _client.dio.post('/api/billing/services', data: {
      'service_code': code,
      'name': name,
      'category': category,
      'standard_price': price,
    });
  }

  Future<void> updateServiceRate(int serviceId, double newPrice) async {
    await _client.dio.put('/api/billing/services/$serviceId/rate', data: {
      'standard_price': newPrice,
    });
  }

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

  Future<List<DailyIncomeSummary>> getDailyIncomeSummary(
      {int days = 30}) async {
    final res = await _client.dio
        .get('/api/invoices/daily-summary', queryParameters: {'days': days});
    final list = res.data as List;
    return list.map((e) => DailyIncomeSummary.fromJson(e)).toList();
  }

  Future<List<Invoice>> getInvoicesByDate(String yyyyMmDd) async {
    final res = await _client.dio
        .get('/api/invoices/by-date', queryParameters: {'date': yyyyMmDd});
    final list = res.data as List;
    return list.map((e) => Invoice.fromJson(e)).toList();
  }
}
