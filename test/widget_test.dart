import 'dart:convert';
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:company_chat_mobile/app/session_scope.dart';
import 'package:company_chat_mobile/core/network/api_client.dart';
import 'package:company_chat_mobile/features/auth/application/session_controller.dart';
import 'package:company_chat_mobile/features/auth/data/session_store.dart';
import 'package:company_chat_mobile/features/chat/application/conversation_controller.dart';
import 'package:company_chat_mobile/features/chat/data/chat_repository.dart';
import 'package:company_chat_mobile/features/chat/data/chat_realtime.dart';
import 'package:company_chat_mobile/features/chat/presentation/chat_page.dart';
import 'package:company_chat_mobile/features/chat/presentation/conversation_info_page.dart';

Map<String, dynamic> message(
  int id,
  String text, {
  int sender = 2,
  String client = '00000000-0000-4000-8000-000000000001',
}) => {
  'id': id,
  'conversation_id': 12,
  'sender_id': sender,
  'sender_name': sender == 2 ? 'Rekan API' : 'Anda',
  'body': text,
  'client_message_id': client,
  'created_at': DateTime.now().toUtc().toIso8601String(),
};
http.Response ok(dynamic data) => http.Response(
  jsonEncode({'success': true, 'data': data}),
  200,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Future<(SessionController, ConversationController)> fixture({
  int messageCount = 1,
  Completer<void>? olderGate,
  int? pinnedId,
}) async {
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
        if (req.url.path.endsWith('/saved')) {
          return ok(
            pinnedId == null
                ? []
                : [
                    {
                      'id': pinnedId,
                      'body': 'Pesan masuk API $pinnedId',
                      'starred': false,
                      'pinned': true,
                    },
                  ],
          );
        }
        if (req.url.path.endsWith('/receipts')) {
          return ok({'last_read_message_id': 0});
        }
        if (req.url.path.endsWith('/messages') && req.method == 'GET') {
          if (req.url.queryParameters.containsKey('before_id') &&
              olderGate != null) {
            await olderGate.future;
          }
          final before =
              int.tryParse(req.url.queryParameters['before_id'] ?? '') ??
              messageCount + 1;
          return ok([
            for (var id = before - 1; id > 0 && id >= before - 50; id--)
              message(
                id,
                messageCount == 1 ? 'Pesan API' : 'Pesan masuk API $id',
                client: 'history-$id',
              ),
          ]);
        }
        if (req.url.path.endsWith('/messages') && req.method == 'POST') {
          final data = jsonDecode(req.body) as Map<String, dynamic>;
          return ok(
            message(
              messageCount == 1 ? 2 : messageCount + 2,
              data['body'] as String,
              sender: 1,
              client: data['client_message_id'] as String,
            ),
          );
        }
        if (req.url.path.endsWith('/shared')) return ok([]);
        return ok({});
      }),
    ),
    MemorySessionStore(),
  );
  await session.login('EMP001', 'Password123');
  return (
    session,
    ConversationController(ChatRepository(session), 12, group: false),
  );
}

class SilentRealtime extends ChatRealtime {
  SilentRealtime(super.session, super.onEvent);
  @override
  Future<void> connect() async {}
}

void main() {
  testWidgets(
    'Bookmark target loads old history and opens the highlighted message',
    (tester) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final (session, controller) = await fixture(messageCount: 100);
      await tester.pumpWidget(
        SessionScope(
          controller: session,
          child: MaterialApp(
            home: ChatDetailPage(
              conversationId: 12,
              controller: controller,
              name: 'Rekan API',
              initials: 'RA',
              initialMessageId: 40,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.messages.any((message) => message.id == 40), isTrue);
      final highlight = find.byKey(const ValueKey('message-highlight-40'));
      expect(highlight, findsOneWidget);
      final decoration =
          tester.widget<AnimatedContainer>(highlight).decoration
              as BoxDecoration;
      expect(decoration.color, const Color(0x33FFB300));
      final rect = tester.getRect(highlight);
      final viewport = tester.getRect(find.byType(ListView));
      expect(rect.top, greaterThanOrEqualTo(viewport.top - 1));
      expect(rect.bottom, lessThanOrEqualTo(viewport.bottom + 1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      session.dispose();
    },
  );
  testWidgets(
    'Tapping pinned banner loads old history and reveals highlighted message',
    (tester) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final (session, controller) = await fixture(
        messageCount: 100,
        pinnedId: 40,
      );
      await tester.pumpWidget(
        SessionScope(
          controller: session,
          child: MaterialApp(
            home: ChatDetailPage(
              conversationId: 12,
              controller: controller,
              name: 'Rekan API',
              initials: 'RA',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(controller.messages.any((message) => message.id == 40), isFalse);
      expect(find.byKey(const ValueKey('message-highlight-40')), findsNothing);
      await tester.tap(find.byKey(const ValueKey('pinned-message-banner')));
      await tester.pumpAndSettle();
      expect(controller.messages.any((message) => message.id == 40), isTrue);
      final highlight = find.byKey(const ValueKey('message-highlight-40'));
      expect(highlight, findsOneWidget);
      final decoration =
          tester.widget<AnimatedContainer>(highlight).decoration
              as BoxDecoration;
      expect(decoration.color, const Color(0x33FFB300));
      final rect = tester.getRect(highlight);
      final viewport = tester.getRect(find.byType(ListView));
      expect(rect.top, greaterThanOrEqualTo(viewport.top - 1));
      expect(rect.bottom, lessThanOrEqualTo(viewport.bottom + 1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      session.dispose();
    },
  );
  testWidgets(
    'Chat opens latest and preserves reading position for new and older messages',
    (tester) async {
      tester.view.physicalSize = const Size(360, 700);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final olderGate = Completer<void>();
      final (session, controller) = await fixture(
        messageCount: 100,
        olderGate: olderGate,
      );
      await tester.pumpWidget(
        SessionScope(
          controller: session,
          child: MaterialApp(
            home: ChatDetailPage(
              conversationId: 12,
              controller: controller,
              name: 'Rekan API',
              initials: 'RA',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final scrollable = find
          .descendant(
            of: find.byType(ChatDetailPage),
            matching: find.byType(Scrollable),
          )
          .first;
      final position = tester.state<ScrollableState>(scrollable).position;
      expect(position.pixels, closeTo(0, 0.1));
      expect(find.text('Pesan masuk API 100'), findsOneWidget);
      expect(find.text('Pesan masuk API 51'), findsNothing);

      await tester.drag(scrollable, const Offset(0, 400));
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(100));
      final visible = find.text('Pesan masuk API 90');
      // Place a known message in view so its screen position can be compared.
      await Scrollable.ensureVisible(tester.element(visible), alignment: 0.5);
      await tester.pumpAndSettle();
      final y = tester.getTopLeft(visible).dy;
      controller.handleEvent({
        'type': 'message.created',
        'message': message(
          101,
          'Pesan realtime terbaru',
          client: 'incoming-101',
        ),
      });
      await tester.pumpAndSettle();
      expect(position.pixels, greaterThan(100));
      expect(tester.getTopLeft(visible).dy, closeTo(y, 2));

      // Reaching the oldest edge loads the next page without pressing a button.
      position.jumpTo(position.maxScrollExtent);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(controller.loading, isTrue);
      final oldestAnchor = find.text('Pesan masuk API 52');
      final oldY = tester.getTopLeft(oldestAnchor).dy;
      olderGate.complete();
      await tester.pumpAndSettle();
      expect(controller.messages.first.id, 1);
      expect(position.pixels, greaterThan(100));
      expect(tester.getTopLeft(oldestAnchor).dy, closeTo(oldY, 2));
      await tester.enterText(find.byType(TextField), 'Pesan dari riwayat');
      await tester.tap(find.byIcon(Icons.send_rounded));
      await tester.pumpAndSettle();
      expect(position.pixels, closeTo(0, 0.1));
      expect(find.text('Pesan dari riwayat'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      session.dispose();
    },
  );
  testWidgets('Chat list, contacts and group creation use API data', (
    tester,
  ) async {
    var created = false;
    final person = {
      'id': 2,
      'name': 'Staff API',
      'employee_code': 'EMP002',
      'department_name': 'Operasional',
      'job_title': 'Kasir',
    };
    final session = SessionController(
      ApiClient(
        baseUrl: 'http://localhost:8082/api/v1',
        client: MockClient((req) async {
          if (req.url.path.endsWith('/login')) {
            return ok({'access_token': 'token', 'expires_in': 86400});
          }
          expect(req.headers['Authorization'], 'Bearer token');
          if (req.url.path.endsWith('/people')) return ok([person]);
          if (req.url.path.endsWith('/presence')) {
            return ok({
              'online_user_ids': [2],
            });
          }
          if (req.url.path.endsWith('/unread')) {
            return ok([
              {'conversation_id': 12, 'count': 3},
            ]);
          }
          if (req.url.path.endsWith('/groups') && req.method == 'POST') {
            final body = jsonDecode(req.body);
            expect(body['name'], 'Grup API');
            expect(body['member_ids'], [2]);
            created = true;
            return ok({'id': 15});
          }
          if (req.url.path.endsWith('/conversations')) {
            return ok([
              {
                'id': 12,
                'type': 'DIRECT',
                'preview': 'Pesan dari server',
                'peer': person,
              },
              {
                'id': 13,
                'type': 'DIRECT',
                'preview': '',
                'peer': {
                  ...person,
                  'id': 3,
                  'name': 'Staff Tanpa Data',
                  'department_name': '',
                  'job_title': '',
                },
              },
              if (created)
                {
                  'id': 15,
                  'type': 'GROUP',
                  'preview': '',
                  'peer': {...person, 'id': 0, 'name': 'Grup API'},
                },
            ]);
          }
          return ok({});
        }),
      ),
      MemorySessionStore(),
    );
    await session.login('EMP001', 'Password123');
    await tester.pumpWidget(
      SessionScope(
        controller: session,
        child: MaterialApp(
          home: Scaffold(body: ChatPage(realtimeFactory: SilentRealtime.new)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Staff API'), findsOneWidget);
    expect(find.text('Operasional \u2022 Kasir'), findsOneWidget);
    expect(
      find.text('Divisi belum diisi \u2022 Jabatan belum diisi'),
      findsOneWidget,
    );
    expect(find.text('Pesan dari server'), findsOneWidget);
    await tester.tap(find.text('Kontak'));
    await tester.pumpAndSettle();
    expect(find.text('EMP002'), findsOneWidget);
    await tester.tap(find.text('Grup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat grup baru'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField), 'Grup API');
    await tester.tap(find.byType(CheckboxListTile));
    await tester.tap(find.text('Buat grup'));
    await tester.pumpAndSettle();
    expect(created, isTrue);
    expect(find.text('Grup API'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    session.dispose();
  });
  testWidgets('Chat preserves attachment controls and loads real history', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final (session, controller) = await fixture();
    await tester.pumpWidget(
      SessionScope(
        controller: session,
        child: MaterialApp(
          home: ChatDetailPage(
            conversationId: 12,
            controller: controller,
            name: 'Rekan API',
            initials: 'RA',
            department: 'Operasional',
            position: 'Kasir',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Pesan API'), findsOneWidget);
    expect(
      tester
          .widget<Text>(find.byKey(const ValueKey('chat-header-staff-info')))
          .data,
      'Operasional \u2022 Kasir',
    );
    expect(find.text('Halo, ada yang bisa dibantu?'), findsNothing);
    await tester.tap(find.byTooltip('Tambah lampiran'));
    await tester.pumpAndSettle();
    expect(find.text('Foto dari galeri'), findsOneWidget);
    expect(find.text('Ambil foto dengan kamera'), findsOneWidget);
    expect(find.text('Pilih file'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    session.dispose();
  });

  testWidgets('Sending uses server acknowledgement and keeps emoji styling', (
    tester,
  ) async {
    final (session, controller) = await fixture();
    await tester.pumpWidget(
      SessionScope(
        controller: session,
        child: MaterialApp(
          home: ChatDetailPage(
            conversationId: 12,
            controller: controller,
            name: 'Rekan API',
            initials: 'RA',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), '\u{1F600}');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(find.text('\u{1F600}')).style?.fontSize, 34);
    expect(controller.messages.where((m) => m.id == 2).length, 1);
    expect(controller.messages.any((m) => m.pending), isFalse);
    final status = find.byKey(const ValueKey('message-status-2'));
    expect(tester.widget<Icon>(status).icon, Icons.check);
    expect(find.byKey(const ValueKey('message-status-1')), findsNothing);
    final incoming = tester.getRect(find.text('Pesan API'));
    final incomingTime = tester.getRect(
      find.byKey(const ValueKey('message-time-1')),
    );
    expect(incomingTime.left, greaterThan(incoming.right));
    expect(incomingTime.bottom, lessThanOrEqualTo(incoming.bottom + 1));
    controller.handleEvent({
      'type': 'conversation.read',
      'message': {'id': 2, 'conversation_id': 12, 'sender_id': 2},
    });
    await tester.pumpAndSettle();
    expect(tester.widget<Icon>(status).icon, Icons.done_all);
    expect(tester.widget<Icon>(status).color, const Color(0xFF0755C9));
    expect(find.byTooltip('Sudah dibaca'), findsOneWidget);
    await tester.tap(find.text('Rekan API'));
    await tester.pumpAndSettle();
    expect(find.byType(ConversationInfoPage), findsOneWidget);
    expect(find.text('Media'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    session.dispose();
  });
}
