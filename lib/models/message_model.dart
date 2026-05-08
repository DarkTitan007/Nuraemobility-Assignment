class ServerMessage {
  final String echoMessage;
  final int counter;
  final int ts;

  const ServerMessage({
    required this.echoMessage,
    required this.counter,
    required this.ts,
  });

  factory ServerMessage.fromJson(Map<String, dynamic> json) {
    return ServerMessage(
      echoMessage: json['echo_message'] as String,
      counter: json['counter'] as int,
      ts: json['ts'] as int,
    );
  }

  @override
  String toString() => '[#$counter] "$echoMessage"  ts=$ts';
}
