import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show Color;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:uuid/uuid.dart';

import '../../features/auth/application/session_controller.dart';
import '../../features/chat/data/chat_repository.dart';
import '../../firebase_options.dart';
import 'push_target.dart';

@pragma('vm:entry-point')
Future<void> firebaseBackgroundMessage(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // FCM displays notification+data messages while backgrounded. Do not display
  // a second local notification or access the staff API from this isolate.
}

Future<bool> initializeAndroidFirebase() async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    FirebaseMessaging.onBackgroundMessage(firebaseBackgroundMessage);
    return true;
  } catch (_) {
    debugPrint('Firebase belum dapat diinisialisasi. Login tetap tersedia.');
    return false;
  }
}

class AndroidPushService {
  AndroidPushService(
    this.session, {
    required this.open,
    required this.visibleConversation,
  });
  final SessionController session;
  final Future<void> Function(PushTarget target) open;
  final int? Function() visibleConversation;
  final _notifications = FlutterLocalNotificationsPlugin();
  final _storage = const FlutterSecureStorage();
  final List<StreamSubscription<dynamic>> _subscriptions = [];
  final Set<String> _seen = {};
  Timer? _retry;
  bool _disposed = false, _syncing = false, _wasSignedIn = false;
  int _generation = 0;
  int? _userId;
  PushTarget? _pending;

  Future<void> start() async {
    await _notifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_chat'),
      ),
      onDidReceiveNotificationResponse: (response) {
        try {
          _accept(
            PushTarget.parse(
              jsonDecode(response.payload ?? '') as Map<String, dynamic>,
            ),
          );
        } catch (_) {
          /* Ignore unrelated or malformed notifications. */
        }
      },
    );
    await _notifications
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(
          const AndroidNotificationChannel(
            'mk_chat_messages',
            'Pesan chat',
            description: 'Notifikasi pesan MK Chat',
            importance: Importance.high,
          ),
        );
    if (_disposed) return;
    _subscriptions.add(
      FirebaseMessaging.onMessage.listen((message) {
        unawaited(_foreground(message));
      }),
    );
    _subscriptions.add(
      FirebaseMessaging.onMessageOpenedApp.listen((message) {
        _accept(PushTarget.parse(message.data));
      }),
    );
    // The Go Admin SDK used by this server targets registration tokens. Keep
    // this compatibility API until both server and Android migrate to FIDs.
    _subscriptions.add(
      // ignore: deprecated_member_use
      FirebaseMessaging.instance.onTokenRefresh.listen((_) {
        _scheduleSync();
      }),
    );
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _accept(PushTarget.parse(initial.data));
    final local = await _notifications.getNotificationAppLaunchDetails();
    if (local?.didNotificationLaunchApp == true) {
      try {
        _accept(
          PushTarget.parse(
            jsonDecode(local!.notificationResponse?.payload ?? '')
                as Map<String, dynamic>,
          ),
        );
      } catch (_) {}
    }
    if (_disposed) return;
    session.addListener(_sessionChanged);
    _sessionChanged();
  }

  void _sessionChanged() {
    final signedIn = session.status == SessionStatus.signedIn;
    if (signedIn && !_wasSignedIn) {
      _wasSignedIn = true;
      _generation++;
      unawaited(_requestAndSync());
    } else if (!signedIn && _wasSignedIn) {
      _wasSignedIn = false;
      _generation++;
      _userId = null;
      _pending = null;
      _seen.clear();
      _retry?.cancel();
      unawaited(_notifications.cancelAll());
    }
  }

  Future<void> _requestAndSync() async {
    try {
      await FirebaseMessaging.instance.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
    } catch (_) {}
    await _sync();
  }

  void _scheduleSync() {
    _retry?.cancel();
    if (!_disposed && _wasSignedIn) {
      _retry = Timer(const Duration(seconds: 30), () {
        unawaited(_sync());
      });
    }
  }

  Future<void> _sync() async {
    if (_disposed || !_wasSignedIn) return;
    if (_syncing) {
      _scheduleSync();
      return;
    }
    _syncing = true;
    final generation = _generation;
    try {
      final me = await ChatRepository(session).me();
      if (_disposed || generation != _generation) return;
      _userId = me['id'] as int;
      final pending = _pending;
      _pending = null;
      if (pending != null && pending.recipientUserId == _userId) {
        await open(pending);
      }
      final settings = await FirebaseMessaging.instance
          .getNotificationSettings();
      if (settings.authorizationStatus == AuthorizationStatus.denied) return;
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) {
        _scheduleSync();
        return;
      }
      var device = await _storage.read(key: 'mk_chat_push_device_id');
      if (device == null) {
        device = const Uuid().v4();
        await _storage.write(key: 'mk_chat_push_device_id', value: device);
      }
      if (_disposed || generation != _generation) return;
      await session.authenticated(
        'PUT',
        'push/devices',
        body: {'device_id': device, 'platform': 'android', 'token': token},
      );
    } catch (_) {
      // Token and credentials must never appear in logs. Retry independently of login.
      _scheduleSync();
    } finally {
      _syncing = false;
    }
  }

  void _accept(PushTarget? target) {
    if (_disposed || target == null) return;
    if (!_wasSignedIn || _userId == null) {
      _pending = target;
      return;
    }
    if (target.recipientUserId == _userId) unawaited(open(target));
  }

  Future<void> _foreground(RemoteMessage message) async {
    final target = PushTarget.parse(message.data);
    if (_disposed ||
        !_wasSignedIn ||
        target == null ||
        target.recipientUserId != _userId) {
      return;
    }
    final key = '${target.recipientUserId}/${target.messageId}';
    if (!_seen.add(key)) return;
    if (_seen.length > 500) _seen.remove(_seen.first);
    if (visibleConversation() == target.conversationId) return;
    try {
      await _notifications.show(
        id: target.conversationId % 2147483647,
        title: 'MK Chat',
        body: 'Ada pesan baru untuk Anda.',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'mk_chat_messages',
            'Pesan chat',
            icon: 'ic_stat_chat',
            color: Color(0xFFFF6500),
            importance: Importance.high,
            priority: Priority.high,
            visibility: NotificationVisibility.private,
          ),
        ),
        payload: jsonEncode(target.toJson()),
      );
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    _generation++;
    session.removeListener(_sessionChanged);
    _retry?.cancel();
    for (final subscription in _subscriptions) {
      unawaited(subscription.cancel());
    }
  }
}
