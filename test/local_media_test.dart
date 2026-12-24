import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:company_chat_mobile/core/media/media_repository.dart';
import 'package:company_chat_mobile/core/media/media_preview_page.dart';
import 'package:company_chat_mobile/core/media/media_store_io.dart';
import 'package:company_chat_mobile/core/media/media_store_memory.dart';
import 'package:company_chat_mobile/core/network/api_client.dart';
import 'package:company_chat_mobile/features/auth/application/session_controller.dart';
import 'package:company_chat_mobile/features/auth/data/session_store.dart';
import 'package:company_chat_mobile/features/chat/presentation/widgets/attachment_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

http.Response jsonResponse(dynamic data) => http.Response(
  jsonEncode({'success': true, 'data': data}),
  200,
  headers: {'content-type': 'application/json'},
);
http.Response loginResponse(int user) => jsonResponse({
  'user': {'id': user},
  'access_token': 'token-$user',
  'expires_in': 2592000,
});

void main() {
  testWidgets(
    'PDF opens inside a full width viewer from the saved local file',
    (tester) async {
      Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
      await tester.runAsync(() => pdfrxFlutterInitialize());
      final session = SessionController(
        ApiClient(
          baseUrl: 'http://localhost/api/v1',
          client: MockClient((req) async => loginResponse(7)),
        ),
        MemorySessionStore(),
      );
      addTearDown(session.dispose);
      await session.login('staff', 'password');
      final store = MemoryMediaStore();
      final media = MediaRepository(session, store);
      final objects = [
        '<< /Type /Catalog /Pages 2 0 R >>',
        '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
        '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 300 500] /Resources << >> >>',
      ];
      var pdf = '%PDF-1.4\n';
      final offsets = <int>[];
      for (var i = 0; i < objects.length; i++) {
        offsets.add(pdf.length);
        pdf += '${i + 1} 0 obj\n${objects[i]}\nendobj\n';
      }
      final xref = pdf.length;
      pdf += 'xref\n0 4\n0000000000 65535 f \n';
      for (final offset in offsets) {
        pdf += '${offset.toString().padLeft(10, '0')} 00000 n \n';
      }
      pdf += 'trailer\n<< /Size 4 /Root 1 0 R >>\nstartxref\n$xref\n%%EOF';
      await media.remember(
        25,
        'document.pdf',
        'application/pdf',
        Uint8List.fromList(ascii.encode(pdf)),
        session.accountEpoch,
      );
      final file = (await media.find(25))!;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaPreviewPage(file: file, repository: media),
        ),
      );
      // PDFium loads on a worker; allow its native completion outside the fake clock.
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 700));
      });
      await tester.pump();
      expect(find.byType(PdfViewer), findsOneWidget);
      for (
        var attempt = 0;
        attempt < 30 && find.text('Halaman 1 / 1').evaluate().isEmpty;
        attempt++
      ) {
        await tester.runAsync(() async {
          await Future<void>.delayed(const Duration(milliseconds: 100));
        });
        await tester.pump();
      }
      expect(find.text('Halaman 1 / 1'), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      final viewer = tester.widget<PdfViewer>(find.byType(PdfViewer));
      final layout = viewer.params.layoutStrategy as SequentialPagesLayout;
      expect(layout.fitMode, PdfFitMode.fill);
      expect(layout.margin, 0);
      expect(
        tester.getSize(find.byType(PdfViewer)).width,
        tester.view.physicalSize.width / tester.view.devicePixelRatio,
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpAndSettle(const Duration(milliseconds: 200));
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets(
    'Bookmark thumbnail downloads once and keeps a bounded proportional preview',
    (tester) async {
      var downloads = 0;
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIHWP4z8DwHwAFgAI/ScLbtAAAAABJRU5ErkJggg==',
      );
      final session = SessionController(
        ApiClient(
          baseUrl: 'http://localhost/api/v1',
          client: MockClient((req) async {
            if (req.url.path.endsWith('/login')) return loginResponse(7);
            downloads++;
            return http.Response.bytes(
              png,
              200,
              headers: {'content-type': 'image/png'},
            );
          }),
        ),
        MemorySessionStore(),
      );
      addTearDown(session.dispose);
      await session.login('staff', 'password');
      final media = MediaRepository(session, MemoryMediaStore());
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: AttachmentTile(
                id: 9,
                name: 'foto.png',
                mime: 'image/png',
                repository: media,
                autoDownload: true,
                imageFit: BoxFit.contain,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(downloads, 1);
      final image = find.byType(Image);
      expect(image, findsOneWidget);
      expect(tester.widget<Image>(image).fit, BoxFit.contain);
      expect(tester.getSize(image), const Size(220, 155));
      await tester.tap(image);
      await tester.pumpAndSettle();
      expect(find.byType(MediaPreviewPage), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      final previewImage = find.descendant(
        of: find.byType(MediaPreviewPage),
        matching: find.byType(Image),
      );
      expect(
        tester.getSize(previewImage).width,
        tester.view.physicalSize.width / tester.view.devicePixelRatio,
      );
      final viewer = tester.widget<InteractiveViewer>(
        find.byType(InteractiveViewer),
      );
      await tester.tap(previewImage);
      await tester.pump(const Duration(milliseconds: 80));
      await tester.tap(previewImage);
      await tester.pumpAndSettle();
      expect(viewer.transformationController!.value.getMaxScaleOnAxis(), 2.5);
      await tester.tap(find.byTooltip('Sesuaikan ke layar'));
      await tester.pumpAndSettle();
      expect(viewer.transformationController!.value.getMaxScaleOnAxis(), 1);
      expect(downloads, 1);
      await tester.pumpWidget(const SizedBox());
    },
  );
  test('Persistent media survives repository restart and expired server without downloading twice', () async {
    final root = await Directory.systemTemp.createTemp('mk-chat-media-');
    addTearDown(() => root.delete(recursive: true));
    var downloads = 0;
    var expired = false;
    final session = SessionController(
      ApiClient(
        baseUrl: 'http://localhost:8080/api/v1',
        client: MockClient((req) async {
          if (req.url.path.endsWith('/login')) return loginResponse(7);
          downloads++;
          expect(req.headers['Authorization'], 'Bearer token-7');
          return expired
              ? http.Response('', 410)
              : http.Response.bytes(utf8.encode('saved file'), 200);
        }),
      ),
      MemorySessionStore(),
    );
    addTearDown(session.dispose);
    await session.login('staff', 'password');
    final media = MediaRepository(
      session,
      PersistentMediaStore(directory: () async => root),
    );
    expect(await media.find(25), isNull);
    expect(downloads, 0);
    final saved = await media.download(25, '../../report.txt', 'text/plain');
    expect(saved.path!.startsWith(root.path), isTrue);
    expect(downloads, 1);
    expired = true;
    final reopened = MediaRepository(
      session,
      PersistentMediaStore(directory: () async => root),
    );
    final local = await reopened.download(25, 'report.txt', 'text/plain');
    expect(utf8.decode(await reopened.read(local)), 'saved file');
    expect(downloads, 1);
    await reopened.remove(local);
    expect(await reopened.find(25), isNull);
    await expectLater(
      reopened.download(25, 'report.txt', 'text/plain'),
      throwsA(isA<ApiException>().having((e) => e.status, 'status', 410)),
    );
    expect(downloads, 2);
  });

  test('Concurrent downloads share one request and interrupted downloads are never cached', () async {
    final entered = Completer<void>();
    final finish = Completer<http.Response>();
    var count = 0;
    final session = SessionController(
      ApiClient(
        baseUrl: 'http://localhost/api/v1',
        client: MockClient((req) async {
          if (req.url.path.endsWith('/login')) return loginResponse(7);
          if (req.url.path.endsWith('/logout')) return jsonResponse({});
          count++;
          entered.complete();
          return finish.future;
        }),
      ),
      MemorySessionStore(),
    );
    addTearDown(session.dispose);
    await session.login('staff', 'password');
    final media = MediaRepository(session, MemoryMediaStore());
    final first = media.download(3, 'a.pdf', 'application/pdf');
    final second = media.download(3, 'a.pdf', 'application/pdf');
    final firstResult = expectLater(first, throwsA(isA<ApiException>()));
    final secondResult = expectLater(second, throwsA(isA<ApiException>()));
    await entered.future;
    await session.logout();
    finish.complete(http.Response.bytes([1, 2, 3], 200));
    await Future.wait([firstResult, secondResult]);
    expect(count, 1);
    await session.login('staff', 'password');
    expect(await media.find(3), isNull);
  });

  test(
    'Local copies are isolated by account and cannot be opened after logout',
    () async {
      var user = 7;
      var downloads = 0;
      final session = SessionController(
        ApiClient(
          baseUrl: 'http://localhost/api/v1',
          client: MockClient((req) async {
            if (req.url.path.endsWith('/login')) return loginResponse(user);
            if (req.url.path.endsWith('/logout')) return jsonResponse({});
            downloads++;
            return http.Response.bytes([user], 200);
          }),
        ),
        MemorySessionStore(),
      );
      addTearDown(session.dispose);
      final media = MediaRepository(session, MemoryMediaStore());
      await session.login('a', 'password');
      final a = await media.download(4, 'a.txt', 'text/plain');
      await session.logout();
      await expectLater(media.read(a), throwsA(isA<ApiException>()));
      user = 8;
      await session.login('b', 'password');
      expect(await media.find(4), isNull);
      await expectLater(media.read(a), throwsA(isA<ApiException>()));
      final b = await media.download(4, 'b.txt', 'text/plain');
      expect(await media.read(b), [8]);
      expect(a.scope, isNot(b.scope));
      expect(downloads, 2);
      await session.logout();
      user = 7;
      await session.login('a', 'password');
      expect(await media.read((await media.find(4))!), [7]);
      expect(downloads, 2);
    },
  );

  test(
    'Partial or truncated disk files are not treated as completed downloads',
    () async {
      final root = await Directory.systemTemp.createTemp('mk-chat-media-');
      addTearDown(() => root.delete(recursive: true));
      final store = PersistentMediaStore(directory: () async => root);
      final saved = await store.save(
        'account7',
        5,
        'report.txt',
        'text/plain',
        Uint8List.fromList([1, 2, 3]),
      );
      await File(saved.path!).writeAsBytes([1]);
      expect(await store.find('account7', 5), isNull);
      expect(await store.find('otherAccount', 5), isNull);
      await expectLater(store.find('../outside', 5), throwsArgumentError);
      await store.save(
        'account7',
        5,
        'report.txt',
        'text/plain',
        Uint8List.fromList([1, 2, 3]),
      );
      expect((await store.find('account7', 5))?.size, 3);
    },
  );

  testWidgets(
    'Image bubble does not fetch until tapped and uses local copy after server expiry',
    (tester) async {
      var downloads = 0;
      final png = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVQIHWP4z8DwHwAFgAI/ScLbtAAAAABJRU5ErkJggg==',
      );
      final session = SessionController(
        ApiClient(
          baseUrl: 'http://localhost/api/v1',
          client: MockClient((req) async {
            if (req.url.path.endsWith('/login')) return loginResponse(7);
            downloads++;
            return http.Response.bytes(
              png,
              200,
              headers: {'content-type': 'image/png'},
            );
          }),
        ),
        MemorySessionStore(),
      );
      addTearDown(session.dispose);
      await session.login('staff', 'password');
      final media = MediaRepository(session, MemoryMediaStore());
      Widget app({bool expired = false}) => MaterialApp(
        home: Scaffold(
          body: Center(
            child: AttachmentTile(
              key: ValueKey(expired),
              id: 9,
              name: 'foto.png',
              mime: 'image/png',
              expired: expired,
              repository: media,
            ),
          ),
        ),
      );
      await tester.pumpWidget(app());
      await tester.pumpAndSettle();
      expect(downloads, 0);
      expect(find.text('Belum diunduh'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('download-attachment-9')));
      await tester.pumpAndSettle();
      expect(downloads, 1);
      expect(find.byType(MediaPreviewPage), findsOneWidget);
      expect(find.byType(Dialog), findsNothing);
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      await tester.pumpWidget(app(expired: true));
      await tester.pumpAndSettle();
      expect(find.textContaining('Di perangkat'), findsOneWidget);
      expect(downloads, 1);
    },
  );
}
