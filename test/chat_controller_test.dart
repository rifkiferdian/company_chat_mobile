import 'dart:convert';
import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:company_chat_mobile/core/network/api_client.dart';
import 'package:company_chat_mobile/features/auth/application/session_controller.dart';
import 'package:company_chat_mobile/features/auth/data/session_store.dart';
import 'package:company_chat_mobile/features/chat/application/conversation_controller.dart';
import 'package:company_chat_mobile/features/chat/data/chat_repository.dart';
import 'package:company_chat_mobile/features/chat/data/chat_realtime.dart';

http.Response ok(dynamic data) =>
    http.Response(jsonEncode({'success': true, 'data': data}), 200);
Map<String, dynamic> message(int id, String client, String body) => {
  'id': id,
  'conversation_id': 12,
  'sender_id': 1,
  'sender_name': 'Anda',
  'body': body,
  'client_message_id': client,
  'created_at': '2026-12-19T08:00:00Z',
};

void main() {
  test(
    'Older page failure retries the same cursor and stops at history end',
    () async {
      final cursors = <String?>[];
      var olderAttempts = 0;
      final session = SessionController(
        ApiClient(
          baseUrl: 'http://localhost:8082/api/v1',
          client: MockClient((req) async {
            if (req.url.path.endsWith('/login')) {
              return ok({'access_token': 'token', 'expires_in': 86400});
            }
            if (req.url.path.endsWith('/me')) {
              return ok({
                'user': {'id': 1},
              });
            }
            if (req.url.path.endsWith('/saved')) return ok([]);
            if (req.url.path.endsWith('/receipts')) {
              return ok({'last_read_message_id': 0});
            }
            final before = req.url.queryParameters['before_id'];
            cursors.add(before);
            if (before == null) {
              return ok([
                for (var i = 100; i >= 51; i--) message(i, 'id$i', 'Pesan $i'),
              ]);
            }
            if (olderAttempts++ == 0) return http.Response('{}', 500);
            return ok([
              for (var i = 50; i >= 48; i--) message(i, 'id$i', 'Pesan $i'),
            ]);
          }),
        ),
        MemorySessionStore(),
      );
      await session.login('EMP001', 'Password123');
      final controller = ConversationController(
        ChatRepository(session),
        12,
        group: false,
      );
      await controller.start(realtime: false);
      await controller.load(older: true);
      expect(controller.failedOlder, isTrue);
      expect(controller.hasMore, isTrue);
      expect(controller.messages.first.id, 51);
      await controller.load(older: true);
      expect(controller.messages.first.id, 48);
      expect(controller.hasMore, isFalse);
      await controller.load(older: true);
      expect(cursors, [null, '51', '51']);
      expect(await controller.ensureMessageLoaded(49), isTrue);
      expect(await controller.ensureMessageLoaded(40), isFalse);
      expect(cursors, [null, '51', '51']);
      controller.dispose();
      session.dispose();
    },
  );
  test('Reconnect recovers more than one page of missed messages', () async {
    var initial = true;
    final session = SessionController(
      ApiClient(
        baseUrl: 'http://localhost:8082/api/v1',
        client: MockClient((req) async {
          if (req.url.path.endsWith('/login')) {
            return ok({'access_token': 'token', 'expires_in': 86400});
          }
          if (req.url.path.endsWith('/me')) {
            return ok({
              'user': {'id': 1},
            });
          }
          if (req.url.path.endsWith('/saved')) return ok([]);
          if (req.url.path.endsWith('/receipts')) {
            return ok({'last_read_message_id': 0});
          }
          if (initial) return ok([message(1, 'id1', 'Awal')]);
          final before =
              int.tryParse(req.url.queryParameters['before_id'] ?? '') ?? 102;
          return ok([
            for (var id = before - 1; id > 0 && id >= before - 50; id--)
              message(id, 'id$id', 'Pesan $id'),
          ]);
        }),
      ),
      MemorySessionStore(),
    );
    await session.login('EMP001', 'Password123');
    final controller = ConversationController(
      ChatRepository(session),
      12,
      group: false,
    );
    await controller.start(realtime: false);
    initial = false;
    await controller.load();
    expect(controller.messages.length, 101);
    expect(controller.messages.first.id, 1);
    expect(controller.messages.last.id, 101);
    controller.dispose();
    session.dispose();
  });

  test(
    'Rejected websocket handshake is handled and retry can be disposed',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final serving = server.listen((req) async {
        req.response.statusCode = 403;
        await req.response.close();
      });
      final session = SessionController(
        ApiClient(
          baseUrl: 'http://127.0.0.1:${server.port}/api/v1',
          client: MockClient(
            (req) async => req.url.path.endsWith('/login')
                ? ok({'access_token': 'token', 'expires_in': 86400})
                : ok({}),
          ),
        ),
        MemorySessionStore(),
      );
      await session.login('EMP001', 'Password123');
      final realtime = ChatRealtime(session, (_) {});
      await realtime.connect();
      realtime.dispose();
      session.dispose();
      await serving.cancel();
      await server.close(force: true);
    },
  );
  test(
    'Retry preserves UUID and HTTP/websocket acknowledgements deduplicate',
    () async {
      var sends = 0;
      String? clientId;
      late ConversationController controller;
      final session = SessionController(
        ApiClient(
          baseUrl: 'http://localhost:8082/api/v1',
          client: MockClient((req) async {
            if (req.url.path.endsWith('/login')) {
              return ok({'access_token': 'token', 'expires_in': 86400});
            }
            expect(req.headers['Authorization'], 'Bearer token');
            if (req.url.path.endsWith('/me')) {
              return ok({
                'user': {'id': 1},
              });
            }
            if (req.url.path.endsWith('/saved')) return ok([]);
            if (req.url.path.endsWith('/receipts')) {
              return ok({'last_read_message_id': 0});
            }
            if (req.method == 'GET') return ok([]);
            sends++;
            final body = jsonDecode(req.body) as Map<String, dynamic>;
            if (sends == 1) {
              clientId = body['client_message_id'] as String;
              return http.Response('{}', 500);
            }
            expect(body['client_message_id'], clientId);
            final event = message(7, clientId!, body['body'] as String);
            controller.handleEvent({
              'type': 'message.created',
              'message': event,
            });
            return ok(event);
          }),
        ),
        MemorySessionStore(),
      );
      await session.login('EMP001', 'Password123');
      controller = ConversationController(
        ChatRepository(session),
        12,
        group: false,
      );
      await controller.start(realtime: false);
      await controller.send('Pesan percobaan');
      expect(controller.messages.single.failed, isTrue);
      await controller.retry(controller.messages.single);
      expect(sends, 2);
      expect(controller.messages.length, 1);
      expect(controller.messages.single.id, 7);
      controller.handleEvent({
        'type': 'message.created',
        'message': message(7, clientId!, 'Pesan percobaan'),
      });
      expect(controller.messages.length, 1);
      controller.handleEvent({
        'type': 'message.created',
        'message': {
          ...message(9, 'other', 'Percakapan lain'),
          'conversation_id': 99,
        },
      });
      expect(controller.messages.length, 1);
      controller.dispose();
      session.dispose();
    },
  );

  test('Realtime authenticates in subprotocol, receives events and closes on logout', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    final received = Completer<Map<String, dynamic>>();
    final closed = Completer<void>();
    final serving = server.listen((request) async {
      expect(request.uri.query, isEmpty);
      expect(request.uri.path, '/api/v1/chat/ws');
      expect(
        request.headers.value('sec-websocket-protocol'),
        contains('bearer.socket-token'),
      );
      final socket = await WebSocketTransformer.upgrade(
        request,
        protocolSelector: (protocols) =>
            protocols.contains('mk-chat') ? 'mk-chat' : null,
      );
      socket.add(
        jsonEncode({
          'type': 'message.created',
          'message': message(8, 'socket', 'Realtime'),
        }),
      );
      socket.listen(
        (_) {},
        onDone: () {
          if (!closed.isCompleted) closed.complete();
        },
      );
    });
    final session = SessionController(
      ApiClient(
        baseUrl: 'http://127.0.0.1:${server.port}/api/v1',
        client: MockClient(
          (req) async => req.url.path.endsWith('/login')
              ? ok({'access_token': 'socket-token', 'expires_in': 86400})
              : ok({}),
        ),
      ),
      MemorySessionStore(),
    );
    await session.login('EMP001', 'Password123');
    final realtime = ChatRealtime(session, (event) {
      if (event['type'] == 'message.created' && !received.isCompleted) {
        received.complete(event);
      }
    });
    await realtime.connect();
    expect(
      (await received.future.timeout(const Duration(seconds: 5)))['type'],
      'message.created',
    );
    await session.logout();
    await closed.future.timeout(const Duration(seconds: 5));
    realtime.dispose();
    session.dispose();
    await serving.cancel();
    await server.close(force: true);
  });
}
