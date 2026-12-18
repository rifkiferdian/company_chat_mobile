import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:company_chat_mobile/app/app.dart';
import 'package:company_chat_mobile/features/dashboard/presentation/blank_dashboard_page.dart';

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
}
