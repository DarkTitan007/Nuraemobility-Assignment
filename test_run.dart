import 'dart:io';
import 'dart:convert';

Future<void> main() async {
  const token = 'io2c4theckles2fo8r78i';
  const baseUrl = 'https://interview.nuraemobility.co.in';
  const wsUrl = 'wss://interview.nuraemobility.co.in/ws?token=$token';

  final client = HttpClient();

  // --- Reset ---
  print('POST /reset ...');
  final resetReq = await client.postUrl(Uri.parse('$baseUrl/reset'));
  resetReq.headers.set('Authorization', 'Bearer $token');
  final resetResp = await resetReq.close();
  final resetBody = await resetResp.transform(utf8.decoder).join();
  print('Reset response: $resetBody');

  // --- WebSocket ---
  print('\nConnecting WebSocket...');
  final ws = await WebSocket.connect(wsUrl);
  print('WebSocket connected.\n');

  final wsResponses = <int, Map<String, dynamic>>{};

  ws.listen(
    (raw) {
      try {
        final data = jsonDecode(raw as String) as Map<String, dynamic>;
        final counter = data['counter'] as int;
        wsResponses[counter] = data;
        print('[WS ←] ${jsonEncode(data)}');
      } catch (_) {
        print('[WS ←] Raw: $raw');
      }
    },
    onDone: () => print('[WS] closed'),
    onError: (e) => print('[WS ERROR] $e'),
    cancelOnError: false,
  );

  for (int i = 1; i <= 30; i++) {
    final msg = 'ping $i';
    ws.add(msg);
    print('[WS →] Sent: $msg');
    await Future<void>.delayed(const Duration(milliseconds: 150));
  }

  // Wait for responses
  await Future<void>.delayed(const Duration(seconds: 3));
  await ws.close();

  // --- Reconcile via REST ---
  print('\nGET /messages ...');
  final msgReq = await client.getUrl(Uri.parse('$baseUrl/messages'));
  msgReq.headers.set('Authorization', 'Bearer $token');
  final msgResp = await msgReq.close();
  final msgBody = await msgResp.transform(utf8.decoder).join();
  final msgData = jsonDecode(msgBody) as Map<String, dynamic>;
  final messages =
      (msgData['messages'] as List<dynamic>).cast<Map<String, dynamic>>();

  for (final m in messages) {
    wsResponses.putIfAbsent(m['counter'] as int, () => m);
  }

  final sorted = wsResponses.values.toList()
    ..sort((a, b) => (a['counter'] as int).compareTo(b['counter'] as int));

  final counters = sorted.map((m) => m['counter']).toList();
  print('\n═══ FINAL ORDERED COUNTER LIST ═══');
  print('Counters: $counters');
  print('\nDetailed ordered messages:');
  for (final m in sorted) {
    print('  [#${m["counter"]}] "${m["echo_message"]}"  ts=${m["ts"]}');
  }

  client.close();
}
