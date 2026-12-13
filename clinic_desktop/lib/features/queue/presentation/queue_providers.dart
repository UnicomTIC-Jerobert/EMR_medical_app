// lib/features/queue/presentation/queue_providers.dart
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../../core/network/api_client.dart';
import '../data/queue_repository.dart';
import '../models/queue_item.dart';

/// Holds the active queue item currently being consulted by doctor
final activeConsultationQueueItemProvider =
    StateProvider<QueueItem?>((ref) => null);

/// Fetches today's live queue via REST
final todayQueueProvider = FutureProvider<List<QueueItem>>((ref) async {
  final repo = ref.watch(queueRepositoryProvider);
  return await repo.getTodayQueue();
});

/// Real-Time WebSocket Connection Provider
final queueWebSocketProvider = Provider<void>((ref) {
  final serverUrl = ref.watch(serverUrlProvider);

  // Convert http://127.0.0.1:8000 -> ws://127.0.0.1:8000/ws/queue
  final wsUrl = serverUrl
          .replaceFirst('http://', 'ws://')
          .replaceFirst('https://', 'wss://') +
      '/ws/queue';

  try {
    final channel = WebSocketChannel.connect(Uri.parse(wsUrl));

    channel.stream.listen((message) {
      try {
        final data = jsonDecode(message);
        if (data['event'] == 'QUEUE_UPDATED') {
          // Instant invalidation of the queue provider -> triggers fresh REST fetch
          ref.invalidate(todayQueueProvider);
        }
      } catch (e) {
        debugPrint("WebSocket message decode error: $e");
      }
    }, onError: (error) {
      debugPrint("WebSocket error: $error");
    }, onDone: () {
      debugPrint("WebSocket connection closed");
    });

    ref.onDispose(() {
      channel.sink.close();
    });
  } catch (e) {
    debugPrint("Failed to establish WebSocket channel: $e");
  }
});
