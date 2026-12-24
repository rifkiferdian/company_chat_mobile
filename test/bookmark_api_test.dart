import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:company_chat_mobile/app/session_scope.dart';
import 'package:company_chat_mobile/core/network/api_client.dart';
import 'package:company_chat_mobile/features/auth/application/session_controller.dart';
import 'package:company_chat_mobile/features/auth/data/session_store.dart';
import 'package:company_chat_mobile/features/bookmarks/presentation/bookmark_page.dart';
import 'package:company_chat_mobile/features/bookmarks/data/bookmark_repository.dart';

http.Response ok(dynamic data) =>
    http.Response(jsonEncode({'success': true, 'data': data}), 200);
Map<String, dynamic> bookmark(int id, String sender) => {
  'id': id,
  'conversation_id': 12,
  'conversation_type': 'GROUP',
  'conversation_name': 'Grup server',
  'sender_name': sender,
  'body': 'Isi lengkap pesan server $id',
  'created_at': '2026-12-19T08:00:00+07:00',
  'saved_at': '2026-12-19T09:00:00+07:00',
};
Map<String, dynamic> page(
  List<Map<String, dynamic>> items, {
  bool more = false,
  String cursor = '',
}) => {'items': items, 'has_more': more, 'next_cursor': cursor};

void main() {
  test('Bookmark parses optional attachment metadata and keeps the target message ID', () {
    final text = BookmarkItem.fromJson(bookmark(7, 'Pengirim'));
    expect(text.attachment, isNull);
    final photo = BookmarkItem.fromJson({
      ...bookmark(7, 'Pengirim'),
      'attachment': {
        'id': 9,
        'name': 'foto.png',
        'mime_type': 'image/png',
        'size': 1024,
        'expired': true,
        'expires_at': '2026-12-24T08:00:00Z',
      },
    });
    expect(photo.id, 7);
    expect(photo.conversationId, 12);
    expect(photo.attachment?.id, 9);
    expect(photo.attachment?.mime, 'image/png');
    expect(photo.attachment?.expired, isTrue);
    expect(photo.attachment?.expiresAt, DateTime.utc(2026, 12, 24, 8));
  });
  testWidgets(
    'Server bookmarks support full detail, cursor pagination and removal',
    (tester) async {
      var removed = false;
      final requests = <Uri>[];
      final controller = SessionController(
        ApiClient(
          baseUrl: 'http://localhost:8082/api/v1',
          client: MockClient((req) async {
            if (req.url.path.endsWith('/login')) {
              return ok({'access_token': 'token', 'expires_in': 86400});
            }
            expect(req.headers['Authorization'], 'Bearer token');
            requests.add(req.url);
            if (req.method == 'PUT') {
              expect(
                req.url.path,
                '/api/v1/chat/conversations/12/messages/7/flags/star',
              );
              expect(jsonDecode(req.body), {'enabled': false});
              removed = true;
              return ok({});
            }
            if (removed) return ok(page([]));
            if (req.url.queryParameters['cursor'] == 'cursor+/=') {
              return ok(page([bookmark(6, 'Pengirim Lama')]));
            }
            return ok(
              page(
                [bookmark(7, 'Pengirim API')],
                more: true,
                cursor: 'cursor+/=',
              ),
            );
          }),
        ),
        MemorySessionStore(),
      );
      await controller.login('EMP001', 'Password123');
      await tester.pumpWidget(
        SessionScope(
          controller: controller,
          child: const MaterialApp(home: Scaffold(body: BookmarkPage())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Pengirim API'), findsOneWidget);
      expect(find.text('Dewi Nuraini'), findsNothing);
      await tester.tap(find.text('Pengirim API'));
      await tester.pumpAndSettle();
      expect(find.byType(BookmarkDetailPage), findsOneWidget);
      expect(find.text('Isi lengkap pesan server 7'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Muat lebih banyak'));
      await tester.pumpAndSettle();
      expect(find.text('Pengirim Lama'), findsOneWidget);
      expect(
        requests.any((u) => u.queryParameters['cursor'] == 'cursor+/='),
        isTrue,
      );
      await tester.tap(find.byTooltip('Hapus dari bookmark').first);
      await tester.pumpAndSettle();
      expect(removed, isTrue);
      expect(find.text('Belum ada pesan tersimpan'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );

  testWidgets('Failed removal retains bookmark and search is sent to API', (
    tester,
  ) async {
    var query = '';
    final controller = SessionController(
      ApiClient(
        baseUrl: 'http://localhost:8082/api/v1',
        client: MockClient((req) async {
          if (req.url.path.endsWith('/login')) {
            return ok({'access_token': 'token', 'expires_in': 86400});
          }
          if (req.method == 'PUT') return http.Response('{}', 500);
          query = req.url.queryParameters['q'] ?? '';
          return ok(page([bookmark(7, 'Pengirim API')]));
        }),
      ),
      MemorySessionStore(),
    );
    await controller.login('EMP001', 'Password123');
    await tester.pumpWidget(
      SessionScope(
        controller: controller,
        child: const MaterialApp(home: Scaffold(body: BookmarkPage())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Hapus dari bookmark'));
    await tester.pumpAndSettle();
    expect(find.text('Pengirim API'), findsOneWidget);
    expect(
      find.text('Server sedang bermasalah. Coba kembali.'),
      findsOneWidget,
    );
    await tester.enterText(find.byType(TextField), 'nota & stok');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(query, 'nota & stok');
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
