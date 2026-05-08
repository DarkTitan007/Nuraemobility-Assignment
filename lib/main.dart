import 'dart:async';
import 'package:flutter/material.dart';
import 'models/message_model.dart';
import 'services/api_service.dart';
import 'services/ws_service.dart';

void main() {
  runApp(const App());
}

class App extends StatelessWidget {
  const App({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'WS Echo Client',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          brightness: Brightness.dark,
          seedColor: const Color(0xFF00D4AA),
        ),
        fontFamily: 'monospace',
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

enum SessionState { idle, running, done, error }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  SessionState _state = SessionState.idle;
  final List<String> _logs = [];
  List<ServerMessage> _ordered = [];
  String _statusMessage = 'Press Start to begin';
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _addLog(String line) {
    setState(() => _logs.add(line));
    // Auto-scroll handled via reverse ListView
  }

  Future<void> _onReset() async {
    if (_state == SessionState.running) return;
    try {
      setState(() {
        _state = SessionState.idle;
        _logs.clear();
        _ordered.clear();
        _statusMessage = 'Resetting…';
      });
      await ApiService.reset();
      setState(() => _statusMessage = 'Reset complete. Press Start.');
      _addLog('✅ Server state reset successfully.');
    } catch (e) {
      setState(() {
        _state = SessionState.error;
        _statusMessage = 'Reset failed: $e';
      });
    }
  }

  Future<void> _onStart() async {
    if (_state == SessionState.running) return;
    setState(() {
      _state = SessionState.running;
      _logs.clear();
      _ordered.clear();
      _statusMessage = 'Connecting…';
    });

    try {
      final results = await WsService.run(
        onMessage: (msg) {
          if (!mounted) return;
          // Real-time display of WS responses is handled via _addLog in onLog.
        },
        onLog: (line) {
          if (!mounted) return;
          _addLog(line);
          if (line.startsWith('✅') || line.startsWith('🔌')) {
            setState(() => _statusMessage = line);
          }
        },
      );

      if (!mounted) return;
      setState(() {
        _state = SessionState.done;
        _ordered = results;
        _statusMessage =
            '✅ Done — ${results.length} messages received in order';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = SessionState.error;
        _statusMessage = 'Error: $e';
      });
      _addLog('❌ Error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isRunning = _state == SessionState.running;

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D1A),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D0D1A),
        elevation: 0,
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: const Color(0xFF00D4AA),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.bolt, color: Colors.black, size: 18),
            ),
            const SizedBox(width: 10),
            const Text(
              'WS Echo Client',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: Colors.white,
                fontFamily: 'sans-serif',
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: _StateChip(state: _state),
          ),
        ],
      ),
      body: Column(
        children: [
          // Status bar
          Container(
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFF151528),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isRunning
                    ? const Color(0xFF00D4AA).withValues(alpha: 0.6)
                    : const Color(0xFF2A2A45),
              ),
            ),
            child: Row(
              children: [
                if (isRunning)
                  AnimatedBuilder(
                    animation: _pulseController,
                    builder: (_, __) => Container(
                      width: 8,
                      height: 8,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color.lerp(
                          const Color(0xFF00D4AA),
                          Colors.transparent,
                          _pulseController.value,
                        ),
                      ),
                    ),
                  )
                else
                  const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    _statusMessage,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFFBBBBCC),
                      fontFamily: 'monospace',
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Action buttons
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: _ActionButton(
                    label: 'Reset',
                    icon: Icons.refresh_rounded,
                    color: const Color(0xFF3A3A5C),
                    textColor: const Color(0xFFBBBBCC),
                    onPressed: isRunning ? null : _onReset,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: _ActionButton(
                    label: isRunning ? 'Running…' : 'Start (30 messages)',
                    icon: isRunning ? Icons.hourglass_top : Icons.play_arrow,
                    color: const Color(0xFF00D4AA),
                    textColor: Colors.black,
                    onPressed: isRunning ? null : _onStart,
                  ),
                ),
              ],
            ),
          ),

          // Tab area: Log / Ordered results
          if (_state == SessionState.done && _ordered.isNotEmpty) ...[
            _SectionLabel(
              label: 'Ordered Results  (${_ordered.length} messages)',
              icon: Icons.check_circle_outline,
              color: const Color(0xFF00D4AA),
            ),
            SizedBox(
              height: 180,
              child: _OrderedTable(messages: _ordered),
            ),
            const Divider(color: Color(0xFF2A2A45), height: 1),
          ],

          _SectionLabel(
            label: 'Console Log',
            icon: Icons.terminal,
            color: const Color(0xFF7B7BCC),
          ),

          // Log
          Expanded(
            child: Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              decoration: BoxDecoration(
                color: const Color(0xFF0A0A18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFF1E1E38)),
              ),
              child: _logs.isEmpty
                  ? const Center(
                      child: Text(
                        'No logs yet.',
                        style: TextStyle(
                          color: Color(0xFF555577),
                          fontSize: 13,
                          fontFamily: 'monospace',
                        ),
                      ),
                    )
                  : ListView.builder(
                      reverse: false,
                      padding: const EdgeInsets.all(12),
                      itemCount: _logs.length,
                      itemBuilder: (_, i) {
                        final line = _logs[i];
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 1),
                          child: Text(
                            line,
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 11.5,
                              color: _logColor(line),
                              height: 1.5,
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Color _logColor(String line) {
    if (line.startsWith('✅') || line.startsWith('[FINAL]')) {
      return const Color(0xFF00D4AA);
    }
    if (line.startsWith('❌') || line.contains('ERROR')) {
      return const Color(0xFFFF6B6B);
    }
    if (line.startsWith('[WS →]')) return const Color(0xFF7EB8FF);
    if (line.startsWith('[WS ←]')) return const Color(0xFFFFD166);
    if (line.startsWith('══')) return const Color(0xFF00D4AA);
    if (line.startsWith('  [#')) return const Color(0xFFCCCCDD);
    return const Color(0xFF888899);
  }
}

// ─── Supporting widgets ──────────────────────────────────────────────────────

class _StateChip extends StatelessWidget {
  const _StateChip({required this.state});
  final SessionState state;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (state) {
      SessionState.idle => ('IDLE', const Color(0xFF555577)),
      SessionState.running => ('RUNNING', const Color(0xFF00D4AA)),
      SessionState.done => ('DONE', const Color(0xFF4CAF50)),
      SessionState.error => ('ERROR', const Color(0xFFFF6B6B)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.2,
          fontFamily: 'monospace',
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.textColor,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final Color color;
  final Color textColor;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.icon(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor:
            onPressed == null ? color.withValues(alpha: 0.35) : color,
        foregroundColor: textColor,
        padding: const EdgeInsets.symmetric(vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
      icon: Icon(icon, size: 18),
      label: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.label,
    required this.icon,
    required this.color,
  });
  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 16, 6),
      child: Row(
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: color,
              letterSpacing: 0.8,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderedTable extends StatelessWidget {
  const _OrderedTable({required this.messages});
  final List<ServerMessage> messages;

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      itemCount: messages.length,
      itemBuilder: (_, i) {
        final msg = messages[i];
        final isEven = i.isEven;
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isEven ? const Color(0xFF12122A) : const Color(0xFF0D0D20),
          ),
          child: Row(
            children: [
              Container(
                width: 32,
                height: 22,
                decoration: BoxDecoration(
                  color: const Color(0xFF00D4AA).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(4),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${msg.counter}',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF00D4AA),
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  msg.echoMessage,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFCCCCDD),
                    fontFamily: 'monospace',
                  ),
                ),
              ),
              Text(
                'ts: ${msg.ts}',
                style: const TextStyle(
                  fontSize: 10,
                  color: Color(0xFF555577),
                  fontFamily: 'monospace',
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
