import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/message_model.dart';
import 'api_service.dart';

typedef OnMessageReceived = void Function(ServerMessage message);
typedef OnLogLine = void Function(String line);

class WsService {
  static const String _wsUrl =
      'wss://interview.nuraemobility.co.in/ws?token=io2c4theckles2fo8r78i';

  static const int _totalMessages = 30;

  /// Runs the full 30-message flow.
  ///
  /// [onMessage] is called every time a WS response arrives.
  /// [onLog]     is called with human-readable status lines.
  ///
  /// Returns the de-duplicated, sorted list of all messages after
  /// reconciling with the REST `/messages` endpoint.
  static Future<List<ServerMessage>> run({
    required OnMessageReceived onMessage,
    required OnLogLine onLog,
  }) async {
    final channel = WebSocketChannel.connect(Uri.parse(_wsUrl));

    // Wait for the connection handshake.
    await channel.ready;
    onLog('✅ WebSocket connected');

    final wsResponses = <int, ServerMessage>{}; // keyed by counter

    // Listen for incoming messages in the background.
    final subscription = channel.stream.listen(
      (raw) {
        try {
          final data = jsonDecode(raw as String) as Map<String, dynamic>;
          final msg = ServerMessage.fromJson(data);
          wsResponses[msg.counter] = msg;
          onLog('[WS ←] ${msg.toString()}');
          onMessage(msg);
        } catch (e) {
          onLog('[WS ←] Could not parse message: $raw');
        }
      },
      onError: (Object err) => onLog('[WS ERROR] $err'),
      onDone: () => onLog('[WS] Connection closed'),
      cancelOnError: false,
    );

    // Send 30 messages sequentially.
    for (int i = 1; i <= _totalMessages; i++) {
      final text = 'ping $i';
      channel.sink.add(text);
      onLog('[WS →] Sent: $text');
      debugPrint('[WS →] Sent: $text');
      // Small gap to avoid overwhelming the server.
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }

    // Give the server a moment to send remaining responses.
    await Future<void>.delayed(const Duration(seconds: 2));

    // Clean up the WebSocket.
    await subscription.cancel();
    await channel.sink.close();
    onLog('🔌 WebSocket closed — reconciling with REST /messages …');

    // Reconcile with REST to recover any dropped WS responses.
    final restMessages = await ApiService.fetchMessages();
    for (final msg in restMessages) {
      wsResponses.putIfAbsent(msg.counter, () => msg);
    }

    // Sort by counter and return.
    final sorted = wsResponses.values.toList()
      ..sort((a, b) => a.counter.compareTo(b.counter));

    onLog('');
    onLog('═══ FINAL ORDERED COUNTER LIST ═══');
    final counters = sorted.map((m) => m.counter).toList();
    onLog('Counters: $counters');
    debugPrint('[FINAL] Counter list: $counters');

    for (final msg in sorted) {
      onLog('  ${msg.toString()}');
      debugPrint('[ORDERED] ${msg.toString()}');
    }

    return sorted;
  }
}
