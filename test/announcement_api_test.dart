import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:company_chat_mobile/core/network/api_client.dart';
import 'package:company_chat_mobile/app/session_scope.dart';
import 'package:company_chat_mobile/features/auth/application/session_controller.dart';
import 'package:company_chat_mobile/features/auth/data/session_store.dart';
import 'package:company_chat_mobile/features/announcements/presentation/announcement_page.dart';

http.Response ok(dynamic data) =>
    http.Response(jsonEncode({'success': true, 'data': data}), 200);
Map<String, dynamic> item(
  int id,
  String title, {
  String content = 'Ringkasan server',
  bool outlet = false,
}) => {
  'id': id,
  'title': title,
  'content': content,
  'outlet_id': outlet ? 8 : null,
  'outlet_name': outlet ? 'Outlet API' : 'Semua outlet',
  'published_at': '2026-12-19T08:00:00+07:00',
};
Map<String, dynamic> page(
  List<Map<String, dynamic>> items, {
  bool more = false,
  int cursor = 0,
}) => {'items': items, 'has_more': more, 'next_cursor': cursor};

void main() {
  testWidgets(
    'Announcements preserve filters, load more, and fetch full detail',
    (tester) async {
      final paths = <Uri>[];
      final controller = SessionController(
        ApiClient(
          baseUrl: 'http://localhost:8082/api/v1',
          client: MockClient((req) async {
            if (req.url.path.endsWith('/login')) {
              return ok({'access_token': 'token', 'expires_in': 86400});
            }
            expect(req.headers['Authorization'], 'Bearer token');
            paths.add(req.url);
            if (req.url.path.endsWith('/7')) {
              return ok(
                item(
                  7,
                  'Judul API',
                  content: 'Isi lengkap dari endpoint detail.',
                ),
              );
            }
            if (req.url.queryParameters['outlet'] == 'mine') {
              return ok(page([item(6, 'Pengumuman outlet', outlet: true)]));
            }
            if (req.url.queryParameters['outlet'] == 'global') {
              return ok(page([item(7, 'Judul API')]));
            }
            if (req.url.queryParameters['before_id'] == '7') {
              return ok(page([item(5, 'Pengumuman lama')]));
            }
            return ok(page([item(7, 'Judul API')], more: true, cursor: 7));
          }),
        ),
        MemorySessionStore(),
      );
      await controller.login('EMP001', 'Password123');
      await tester.pumpWidget(
        SessionScope(
          controller: controller,
          child: const MaterialApp(home: Scaffold(body: AnnouncementPage())),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Judul API'), findsOneWidget);
      expect(find.text('Jadwal operasional akhir tahun'), findsNothing);
      await tester.tap(find.text('Muat lebih banyak'));
      await tester.pumpAndSettle();
      expect(find.text('Pengumuman lama'), findsOneWidget);
      await tester.tap(find.text('Judul API'));
      await tester.pumpAndSettle();
      expect(find.text('Isi lengkap dari endpoint detail.'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Outlet saya'));
      await tester.pumpAndSettle();
      expect(find.text('Pengumuman outlet'), findsOneWidget);
      expect(find.text('Judul API'), findsNothing);
      await tester.tap(find.text('Umum'));
      await tester.pumpAndSettle();
      expect(find.text('Judul API'), findsOneWidget);
      expect(
        paths.any((uri) => uri.queryParameters['before_id'] == '7'),
        isTrue,
      );
      expect(
        paths.any((uri) => uri.queryParameters['outlet'] == 'mine'),
        isTrue,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      controller.dispose();
    },
  );

  testWidgets('Older search responses do not replace newer results', (
    tester,
  ) async {
    final oldResponse = Completer<http.Response>();
    final controller = SessionController(
      ApiClient(
        baseUrl: 'http://localhost:8082/api/v1',
        client: MockClient((req) async {
          if (req.url.path.endsWith('/login')) {
            return ok({'access_token': 'token', 'expires_in': 86400});
          }
          if (req.url.queryParameters['q'] == 'lama') return oldResponse.future;
          if (req.url.queryParameters['q'] == 'baru') {
            return ok(page([item(2, 'Hasil baru')]));
          }
          return ok(page([]));
        }),
      ),
      MemorySessionStore(),
    );
    await controller.login('EMP001', 'Password123');
    await tester.pumpWidget(
      SessionScope(
        controller: controller,
        child: const MaterialApp(home: Scaffold(body: AnnouncementPage())),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'lama');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.enterText(find.byType(TextField), 'baru');
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpAndSettle();
    expect(find.text('Hasil baru'), findsOneWidget);
    oldResponse.complete(ok(page([item(1, 'Hasil lama')])));
    await tester.pumpAndSettle();
    expect(find.text('Hasil lama'), findsNothing);
    expect(find.text('Hasil baru'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });
}
