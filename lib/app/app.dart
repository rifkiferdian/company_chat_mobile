import 'package:material_ui/material_ui.dart';

import '../core/network/api_client.dart';
import '../features/auth/application/session_controller.dart';
import '../features/auth/data/session_store.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import 'session_scope.dart';
import 'theme.dart';

class MkChatApp extends StatefulWidget {
  const MkChatApp({super.key, this.session});
  final SessionController? session;
  @override
  State<MkChatApp> createState() => _MkChatAppState();
}

class _MkChatAppState extends State<MkChatApp> {
  late final SessionController _session;
  final _navigatorKey = GlobalKey<NavigatorState>();
  SessionStatus? _lastStatus;
  void _sessionChanged() {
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
    _session.restore();
  }

  @override
  void dispose() {
    _session.removeListener(_sessionChanged);
    if (widget.session == null) _session.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SessionScope(
    controller: _session,
    child: MaterialApp(
      navigatorKey: _navigatorKey,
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
