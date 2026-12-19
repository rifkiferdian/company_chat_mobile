import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:company_chat_mobile/app/app.dart';
import 'package:company_chat_mobile/core/network/api_client.dart';
import 'package:company_chat_mobile/features/auth/application/session_controller.dart';
import 'package:company_chat_mobile/features/auth/data/session_store.dart';
import 'package:company_chat_mobile/features/dashboard/presentation/dashboard_page.dart';

http.Response response(dynamic data, {int status = 200}) => http.Response(
  jsonEncode({'success': status == 200, 'data': data}),
  status,
  headers: {'content-type': 'application/json'},
);
Map<String, dynamic> session(String token, {int ttl = 86400}) => {
  'access_token': token,
  'expires_in': ttl,
};
final dashboard = {
  'user': {'name': 'Staff Asli', 'employee_code': 'EMP001'},
  'stats': {'unread_messages': 7, 'conversations': 3},
  'outlets': [
    {'name': 'Outlet Server'},
  ],
  'announcements': [],
};

void main() {
  testWidgets('Real login uses API and displays server dashboard', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = <String>[];
    final controller = SessionController(
      ApiClient(
        baseUrl: 'http://localhost:8080/api/v1',
        client: MockClient((req) async {
          requests.add(req.url.path);
          if (req.url.path.endsWith('/login')) {
            expect(jsonDecode(req.body), {
              'identity': 'EMP001',
              'password': 'Password123',
            });
            return response(session('token-new'));
          }
          expect(req.headers['Authorization'], 'Bearer token-new');
          return response(dashboard);
        }),
      ),
      MemorySessionStore(),
    );
    await tester.pumpWidget(MkChatApp(session: controller));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'EMP001');
    await tester.enterText(find.byType(TextFormField).at(1), 'Password123');
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardPage), findsOneWidget);
    // Exercise retained State initialization after a development hot reload.
    // ignore: invalid_use_of_protected_member
    tester.state(find.byType(DashboardPage)).reassemble();
    await tester.pumpAndSettle();
    expect(find.text('Beranda'), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(find.text('Staff Asli'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Outlet Server'), 200);
    expect(find.text('Outlet Server'), findsOneWidget);
    expect(requests, ['/api/v1/auth/login', '/api/v1/dashboard']);
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  testWidgets('Rejected credentials do not open dashboard', (tester) async {
    final controller = SessionController(
      ApiClient(
        baseUrl: 'http://localhost:8080/api/v1',
        client: MockClient((_) async => response(null, status: 401)),
      ),
      MemorySessionStore(),
    );
    await tester.pumpWidget(MkChatApp(session: controller));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'EMP001');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong');
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(DashboardPage), findsNothing);
    expect(
      find.text('Sesi berakhir atau kredensial tidak sesuai.'),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox());
    controller.dispose();
  });

  test(
    'Concurrent requests rotate once and logout revokes new token',
    () async {
      final store = MemorySessionStore();
      var refreshes = 0;
      final controller = SessionController(
        ApiClient(
          baseUrl: 'http://localhost:8080/api/v1',
          client: MockClient((req) async {
            if (req.url.path.endsWith('/login')) {
              return response(session('old', ttl: 120));
            }
            if (req.url.path.endsWith('/refresh')) {
              refreshes++;
              expect(req.headers['Authorization'], 'Bearer old');
              return response(session('new'));
            }
            expect(req.headers['Authorization'], 'Bearer new');
            return response({});
          }),
        ),
        store,
      );
      await controller.login('EMP001', 'Password123');
      await Future.wait([
        controller.authenticated('GET', 'dashboard'),
        controller.authenticated('GET', 'auth/me'),
      ]);
      expect(refreshes, 1);
      await controller.logout();
      expect(controller.status, SessionStatus.signedOut);
      expect(await store.read(), isNull);
      controller.dispose();
    },
  );

  test('Restored token is verified with server before opening app', () async {
    final store = MemorySessionStore();
    await store.write(
      jsonEncode({
        'token': 'revoked',
        'expires_at': DateTime.now()
            .add(const Duration(hours: 1))
            .toIso8601String(),
      }),
    );
    final controller = SessionController(
      ApiClient(
        baseUrl: 'http://localhost:8080/api/v1',
        client: MockClient((req) async {
          expect(req.url.path, '/api/v1/auth/me');
          return response(null, status: 401);
        }),
      ),
      store,
    );
    await controller.restore();
    expect(controller.status, SessionStatus.signedOut);
    expect(await store.read(), isNull);
    controller.dispose();
  });
}
