// lib/features/settings/data/settings_repository.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/network/api_client.dart';
import '../models/clinic_settings.dart';

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  final client = ref.watch(apiClientProvider);
  return SettingsRepository(client);
});

class SettingsRepository {
  final ApiClient _client;
  SettingsRepository(this._client);

  Future<ClinicSettings> getClinicSettings() async {
    final res = await _client.dio.get('/api/settings/clinic');
    return ClinicSettings.fromJson(res.data);
  }

  Future<void> updateClinicSettings(ClinicSettings settings) async {
    await _client.dio.put('/api/settings/clinic', data: settings.toJson());
  }
}