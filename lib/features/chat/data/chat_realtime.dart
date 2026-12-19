import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../../auth/application/session_controller.dart';

typedef RealtimeFactory = ChatRealtime Function(
  SessionController session,
  void Function(Map<String, dynamic>) onEvent,
);

class ChatRealtime {
  ChatRealtime(this.session, this.onEvent) {
    session.addListener(_sessionChanged);
  }
  final SessionController session;
  final void Function(Map<String, dynamic>) onEvent;
  WebSocketChannel? _channel;
  StreamSubscription<dynamic>? _subscription;
  Timer? _retry;
  bool _disposed = false, _connecting = false;
  int _attempt = 0;
  void _sessionChanged() {
    if (session.status != SessionStatus.signedIn) dispose();
  }

  Future<void> connect() async {
    if (_disposed || _connecting) return;
    _retry?.cancel();
    _connecting = true;
    try {
      // Validate revocation through REST because browsers hide handshake status.
      await session.authenticated('GET', 'auth/me');
      await session.authorized((token) async {
        if (_disposed) return;
        final base = Uri.parse(session.api.baseUrl);
        final uri = base.replace(
          scheme: base.scheme == 'https' ? 'wss' : 'ws',
          path: '${base.path.replaceFirst(RegExp(r'/+$'), '')}/chat/ws',
        );
        final channel = WebSocketChannel.connect(
          uri,
          protocols: ['mk-chat', 'bearer.$token'],
        );
        _channel = channel;
        _subscription = channel.stream.listen(
          (raw) {
            if (_disposed) return;
            try {
              final event = jsonDecode(raw as String);
              if (event is Map<String, dynamic>) onEvent(event);
            } catch (_) {
              /* Ignore malformed events; history remains authoritative. */
            }
          },
          onError: (_) => _schedule(),
          onDone: _schedule,
          cancelOnError: true,
        );
        await channel.ready.timeout(const Duration(seconds: 10));
        if (_disposed) {
          channel.sink.close();
          return;
        }
        _attempt = 0;
        onEvent({'type': 'connected'});
      });
    } catch (_) {
      _schedule();
    } finally {
      _connecting = false;
    }
  }

  void _schedule() {
    if (_disposed || _retry?.isActive == true) return;
    _subscription?.cancel();
    _channel?.sink.close();
    _channel = null;
    final delay = 1 << (_attempt++).clamp(0, 5);
    _retry = Timer(Duration(seconds: delay), connect);
  }

  void dispose() {
    if (_disposed) return;
    _disposed = true;
    session.removeListener(_sessionChanged);
    _retry?.cancel();
    _subscription?.cancel();
    _channel?.sink.close();
  }
}
