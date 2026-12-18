import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:company_chat_mobile/app/app.dart';
import 'package:company_chat_mobile/features/dashboard/presentation/blank_dashboard_page.dart';
import 'package:company_chat_mobile/features/chat/presentation/chat_page.dart';
import 'package:company_chat_mobile/features/announcements/presentation/announcement_page.dart';
import 'package:company_chat_mobile/features/bookmarks/presentation/bookmark_page.dart';
import 'package:company_chat_mobile/features/profile/presentation/profile_page.dart';
import 'package:company_chat_mobile/features/chat/presentation/conversation_info_page.dart';

void main() {
  testWidgets('Empty login shows validation errors', (tester) async {
    await tester.pumpWidget(const MkChatApp());
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pump();
    expect(find.text('Email atau kode pegawai wajib diisi'), findsOneWidget);
    expect(find.text('Kata sandi wajib diisi'), findsOneWidget);
    expect(find.byType(BlankDashboardPage), findsNothing);
  });

  testWidgets('Filled login opens blank dashboard', (tester) async {
    await tester.pumpWidget(const MkChatApp());
    await tester.enterText(find.byType(TextFormField).at(0), 'STAFF001');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'contoh-kata-sandi',
    );
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();
    expect(find.byType(BlankDashboardPage), findsOneWidget);
  });

  testWidgets('Dashboard opens chat and contacts', (tester) async {
    await tester.pumpWidget(const MkChatApp());
    await tester.enterText(find.byType(TextFormField).at(0), 'STAFF001');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'contoh-kata-sandi',
    );
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Chat').last);
    await tester.pumpAndSettle();
    expect(find.byType(ChatPage), findsOneWidget);
    expect(find.text('Percakapan'), findsOneWidget);
    expect(find.text('Operasional • Staff Kasir'), findsWidgets);

    await tester.tap(find.text('Budi Santoso'));
    await tester.pumpAndSettle();
    expect(find.text('Operasional • Staff Kasir'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kontak'));
    await tester.pumpAndSettle();
    expect(find.text('Dewi Nuraini'), findsOneWidget);

    await tester.tap(find.text('Grup'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Buat grup baru'));
    await tester.pumpAndSettle();
    expect(find.byType(CreateGroupPage), findsOneWidget);
  });

  testWidgets('Announcement page filters outlet news and opens detail', (
    tester,
  ) async {
    await tester.pumpWidget(const MkChatApp());
    await tester.enterText(find.byType(TextFormField).at(0), 'STAFF001');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'contoh-kata-sandi',
    );
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pengumuman').last);
    await tester.pumpAndSettle();
    expect(find.byType(AnnouncementPage), findsOneWidget);
    await tester.tap(find.text('Outlet saya'));
    await tester.pumpAndSettle();
    expect(find.text('Pembaruan prosedur kasir'), findsOneWidget);
    expect(find.text('Jadwal operasional akhir tahun'), findsNothing);
    await tester.tap(find.text('Pembaruan prosedur kasir'));
    await tester.pumpAndSettle();
    expect(find.byType(AnnouncementDetailPage), findsOneWidget);
  });

  testWidgets('Bookmark page opens a saved message', (tester) async {
    await tester.pumpWidget(const MkChatApp());
    await tester.enterText(find.byType(TextFormField).at(0), 'STAFF001');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'contoh-kata-sandi',
    );
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bookmark').last);
    await tester.pumpAndSettle();
    expect(find.byType(BookmarkPage), findsOneWidget);
    await tester.tap(find.text('Dewi Nuraini'));
    await tester.pumpAndSettle();
    expect(find.byType(BookmarkDetailPage), findsOneWidget);
  });

  testWidgets('Profile page opens and logout returns to login', (tester) async {
    await tester.pumpWidget(const MkChatApp());
    await tester.enterText(find.byType(TextFormField).at(0), 'STAFF001');
    await tester.enterText(
      find.byType(TextFormField).at(1),
      'contoh-kata-sandi',
    );
    await tester.ensureVisible(find.text('Masuk'));
    await tester.tap(find.text('Masuk'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Keluar dari akun'), 300);
    await tester.tap(find.text('Keluar dari akun'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Keluar').last);
    await tester.pumpAndSettle();
    expect(find.text('Selamat datang\nkembali!'), findsOneWidget);
  });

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
