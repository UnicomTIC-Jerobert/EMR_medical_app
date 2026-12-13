// lib/features/queue/data/queue_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/queue_item.dart';

final queueRepositoryProvider = Provider<QueueRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return QueueRepository(client);
});

class QueueRepository {
  final ApiClient _client;

  QueueRepository(this._client);

  Future<List<QueueItem>> getTodayQueue() async {
    final res = await _client.dio.get('/api/queue/today');
    final List<dynamic> data = res.data;
    return data
        .map((json) => QueueItem.fromJson(Map<String, dynamic>.from(json)))
        .toList();
  }

  Future<Map<String, dynamic>> checkInPatient(String patientId) async {
    final res = await _client.dio
        .post('/api/queue/checkin', data: {'patient_id': patientId});
    return Map<String, dynamic>.from(res.data);
  }

  Future<void> callPatient(int queueId) async {
    await _client.dio.put('/api/queue/$queueId/call');
  }

  Future<void> sendToPharmacy(int queueId, String visitId) async {
    await _client.dio.put('/api/queue/$queueId/send-to-pharmacy',
        data: {'visit_id': visitId});
  }

  Future<void> completeDispensing(int queueId) async {
    await _client.dio.put('/api/queue/$queueId/complete');
  }

  Future<void> cancelQueue(int queueId) async {
    await _client.dio.delete('/api/queue/$queueId');
  }
}
