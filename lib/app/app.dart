import 'package:material_ui/material_ui.dart';

import '../core/network/api_client.dart';
import '../core/notifications/android_push_service.dart';
import '../core/notifications/chat_route_observer.dart';
import '../core/notifications/push_target.dart';
import '../features/chat/data/chat_repository.dart';
import '../features/chat/presentation/chat_page.dart';
import '../features/auth/application/session_controller.dart';
import '../features/auth/data/session_store.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import 'session_scope.dart';
import 'theme.dart';

class MkChatApp extends StatefulWidget {
  const MkChatApp({super.key, this.session, this.pushEnabled = false});
  final SessionController? session;
  final bool pushEnabled;
  @override
  State<MkChatApp> createState() => _MkChatAppState();
}

class _MkChatAppState extends State<MkChatApp> {
  late final SessionController _session;
  final _navigatorKey = GlobalKey<NavigatorState>();
  final _chatRoutes = ChatRouteObserver();
  AndroidPushService? _push;
  bool _openingPush = false;

  Future<void> _openPush(PushTarget target) async {
    if (!mounted || _openingPush || _session.status != SessionStatus.signedIn) {
      return;
    }
    if (_chatRoutes.visibleConversation == target.conversationId) return;
    _openingPush = true;
    final generation = _sessionGeneration;
    try {
      final repo = ChatRepository(_session);
      final user = await repo.me();
      if (user['id'] != target.recipientUserId) return;
      final conversations = await repo.conversations();
      final chat = conversations
          .where((c) => c['id'] == target.conversationId)
          .firstOrNull;
      if (chat == null ||
          !mounted ||
          _session.status != SessionStatus.signedIn ||
          generation != _sessionGeneration) {
        return;
      }
      final peer = chat['peer'] as Map<String, dynamic>;
      final group = chat['type'] == 'GROUP';
      final name =
          (group ? chat['name'] : peer['name']) as String? ?? 'Percakapan';
      final department = peer['department_name'] as String?;
      final position = peer['job_title'] as String?;
      // History still goes through the protected API. Payload text never becomes UI data.
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || generation != _sessionGeneration) return;
      _navigatorKey.currentState?.push(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: 'chat/${target.conversationId}'),
          builder: (_) => ChatDetailPage(
            conversationId: target.conversationId,
            name: name,
            initials: initialsOf(name),
            isGroup: group,
            department: department,
            position: position,
            staffInfo: group
                ? null
                : [
                    department,
                    position,
                  ].whereType<String>().where((s) => s.isNotEmpty).join(' • '),
            avatarUserId: group ? null : peer['id'] as int?,
          ),
        ),
      );
    } catch (_) {
      // A deleted conversation, revoked session or offline API cannot open a private route.
    } finally {
      _openingPush = false;
    }
  }

  SessionStatus? _lastStatus;
  int _sessionGeneration = 0;
  void _sessionChanged() {
    if (_lastStatus != _session.status) _sessionGeneration++;
    if (_lastStatus == SessionStatus.signedIn &&
        _session.status != SessionStatus.signedIn) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _navigatorKey.currentState?.popUntil((route) => route.isFirst);
        }
      });
    }
    _lastStatus = _session.status;
  }

  @override
  void initState() {
    super.initState();
    _session =
        widget.session ??
        SessionController(ApiClient.configured(), platformSessionStore());
    _session.addListener(_sessionChanged);
    if (widget.pushEnabled) {
      _push = AndroidPushService(
        _session,
        open: _openPush,
        visibleConversation: () => _chatRoutes.visibleConversation,
      );
      _push!.start().catchError((Object _) {
        debugPrint('Notifikasi belum dapat diaktifkan.');
      });
    }
    _session.restore();
  }

  @override
  void dispose() {
    _session.removeListener(_sessionChanged);
    _push?.dispose();
    if (widget.session == null) _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SessionScope(
    controller: _session,
    child: MaterialApp(
      navigatorKey: _navigatorKey,
      navigatorObservers: [_chatRoutes],
      title: 'MK Chat',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: ListenableBuilder(
        listenable: _session,
        builder: (context, _) => switch (_session.status) {
          SessionStatus.starting => const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          ),
          SessionStatus.signedOut => const LoginPage(),
          SessionStatus.signedIn => const DashboardPage(),
          SessionStatus.unavailable => Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_session.error ?? 'Sesi belum dapat diperiksa.'),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: _session.restore,
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        },
      ),
    ),
  );
}
