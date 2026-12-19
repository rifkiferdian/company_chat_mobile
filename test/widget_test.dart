import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:company_chat_mobile/features/chat/presentation/chat_page.dart';
import 'package:company_chat_mobile/features/chat/presentation/conversation_info_page.dart';

void main() {
  testWidgets('Chat detail offers photo, camera, file, and emoji controls', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChatDetailPage(name: 'Budi Santoso', initials: 'BS'),
      ),
    );
    expect(find.byTooltip('Pilih emoji'), findsOneWidget);
    await tester.tap(find.byTooltip('Tambah lampiran'));
    await tester.pumpAndSettle();
    expect(find.text('Foto dari galeri'), findsOneWidget);
    expect(find.text('Ambil foto dengan kamera'), findsOneWidget);
    expect(find.text('Pilih file'), findsOneWidget);
  });

  testWidgets('Emoji only message is larger than a message with text', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChatDetailPage(name: 'Budi Santoso', initials: 'BS'),
      ),
    );
    await tester.enterText(find.byType(TextField), '😀');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    expect(tester.widget<Text>(find.text('😀')).style?.fontSize, 34);

    await tester.enterText(find.byType(TextField), 'Halo 😀');
    await tester.tap(find.byIcon(Icons.send_rounded));
    await tester.pump();
    expect(tester.widget<Text>(find.text('Halo 😀')).style?.fontSize, 13);
  });

  testWidgets('Tapping chat header opens staff and group info', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChatDetailPage(
          name: 'Budi Santoso',
          initials: 'BS',
          department: 'Operasional',
          position: 'Staff Kasir',
        ),
      ),
    );
    await tester.tap(find.text('Budi Santoso'));
    await tester.pumpAndSettle();
    expect(find.byType(ConversationInfoPage), findsOneWidget);
    expect(find.text('Operasional'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      const MaterialApp(
        home: ChatDetailPage(
          name: 'Tim Kasir Gejayan',
          initials: 'TG',
          isGroup: true,
        ),
      ),
    );
    await tester.tap(find.text('Tim Kasir Gejayan'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Anggota grup'), 250);
    expect(find.text('Anggota grup'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Media'), 250);
    expect(find.text('Media'), findsOneWidget);
  });

  testWidgets('Message menu supports reply, star, pin, and copy', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ChatDetailPage(name: 'Budi Santoso', initials: 'BS'),
      ),
    );
    await tester.tap(find.byTooltip('Aksi pesan'));
    await tester.pumpAndSettle();
    expect(find.text('Teruskan'), findsOneWidget);
    expect(find.text('Beri bintang'), findsOneWidget);
    await tester.tap(find.text('Balas'));
    await tester.pumpAndSettle();
    expect(find.text('Membalas: Halo, ada yang bisa dibantu?'), findsOneWidget);

    await tester.tap(find.byTooltip('Aksi pesan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sematkan'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Lepas sematan'), findsOneWidget);

    await tester.tap(find.byTooltip('Aksi pesan'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Salin'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  });
}
