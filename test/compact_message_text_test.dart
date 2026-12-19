import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:company_chat_mobile/features/chat/presentation/widgets/compact_message_text.dart';

void main() {
  testWidgets('Short message shares its line with the time', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 240,
              child: CompactMessageText(
                text: 'Halo',
                style: TextStyle(fontSize: 13),
                trailing: Text('10:25', style: TextStyle(fontSize: 9)),
                trailingWidth: 35,
                trailingHeight: 16,
              ),
            ),
          ),
        ),
      ),
    );
    final text = tester.getRect(find.text('Halo'));
    final time = tester.getRect(find.text('10:25'));
    expect(time.left, greaterThan(text.right));
    expect((text.center.dy - time.center.dy).abs(), lessThan(5));
    expect(tester.takeException(), isNull);
  });
  testWidgets('Long messages and large text do not overlap metadata', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.6)),
          child: Scaffold(
            body: Center(
              child: SizedBox(
                width: 180,
                child: CompactMessageText(
                  text: 'Pesan panjang untuk memastikan waktu tetap terbaca dan tidak menimpa isi pesan.',
                  style: const TextStyle(fontSize: 13),
                  trailing: const Text('10:25', style: TextStyle(fontSize: 9)),
                  trailingWidth: 52,
                  trailingHeight: 20,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.text('10:25'), findsOneWidget);
    final body = find.text(
      'Pesan panjang untuk memastikan waktu tetap terbaca dan tidak menimpa isi pesan.',
    );
    final paragraph = tester.renderObject<RenderParagraph>(body);
    final origin = paragraph.localToGlobal(Offset.zero);
    final metadata = tester.getRect(find.text('10:25'));
    final boxes = paragraph.getBoxesForSelection(
      TextSelection(
        baseOffset: 0,
        extentOffset: tester.widget<Text>(body).data!.length,
      ),
    );
    for (final box in boxes) {
      expect(box.toRect().shift(origin).overlaps(metadata), isFalse);
    }
    expect(tester.takeException(), isNull);
  });
}
