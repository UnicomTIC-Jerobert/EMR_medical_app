// lib/core/network/server_settings_dialog.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../theme/app_theme.dart';
import 'api_client.dart';

class ServerSettingsDialog extends ConsumerStatefulWidget {
  const ServerSettingsDialog({super.key});

  @override
  ConsumerState<ServerSettingsDialog> createState() =>
      _ServerSettingsDialogState();
}

class _ServerSettingsDialogState extends ConsumerState<ServerSettingsDialog> {
  late TextEditingController _urlController;
  bool _isChecking = false;
  bool? _isConnected;

  @override
  void initState() {
    super.initState();
    _urlController = TextEditingController(text: ref.read(serverUrlProvider));
  }

  @override
  void dispose() {
    _urlController.dispose();
    super.dispose();
  }

  Future<void> _testConnection() async {
    setState(() {
      _isChecking = true;
      _isConnected = null;
    });

    final tempClient = ApiClient(_urlController.text.trim());
    final success = await tempClient.checkConnection();

    if (mounted) {
      setState(() {
        _isChecking = false;
        _isConnected = success;
      });
    }
  }

  void _saveSettings() {
    ref.read(serverUrlProvider.notifier).state = _urlController.text.trim();
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Server endpoint updated!'),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      backgroundColor: AppColors.bgSurface,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  FaIcon(FontAwesomeIcons.server,
                      size: 16, color: AppColors.primary),
                  SizedBox(width: 10),
                  Text("Server Connection Settings",
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                ],
              ),
              const Divider(height: 24, color: AppColors.border),
              const Text(
                "If running on the main machine, use: http://127.0.0.1:8000\nIf running on the client laptop, use the host IP: http://192.168.1.X:8000",
                style: TextStyle(fontSize: 12, color: AppColors.textMuted),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _urlController,
                decoration: InputDecoration(
                  labelText: "FastAPI Server URL",
                  hintText: "http://127.0.0.1:8000",
                  suffixIcon: IconButton(
                    icon: _isChecking
                        ? const SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.network_check, size: 20),
                    onPressed: _isChecking ? null : _testConnection,
                  ),
                ),
              ),
              if (_isConnected != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Icon(
                      _isConnected! ? Icons.check_circle : Icons.error,
                      size: 16,
                      color:
                          _isConnected! ? AppColors.success : AppColors.danger,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      _isConnected!
                          ? "Successfully connected to server!"
                          : "Could not reach server. Check IP & port.",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _isConnected!
                            ? AppColors.success
                            : AppColors.danger,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text("Cancel")),
                  const SizedBox(width: 10),
                  ElevatedButton(
                      onPressed: _saveSettings,
                      child: const Text("Save & Connect")),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
