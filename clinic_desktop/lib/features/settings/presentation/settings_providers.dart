// lib/features/settings/presentation/settings_providers.dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../data/settings_repository.dart';
import '../models/clinic_settings.dart';

final clinicSettingsProvider = FutureProvider<ClinicSettings>((ref) async {
  return ref.watch(settingsRepositoryProvider).getClinicSettings();
});
