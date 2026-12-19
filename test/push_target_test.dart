import 'package:company_chat_mobile/core/notifications/push_target.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Push payload requires type, conversation, message and recipient', () {
    final payload = const PushTarget(12, 34, 56).toJson();
    final parsed = PushTarget.parse(payload)!;
    expect(parsed.conversationId, 12);
    expect(parsed.messageId, 34);
    expect(parsed.recipientUserId, 56);
    for (final key in payload.keys) {
      expect(PushTarget.parse({...payload}..remove(key)), isNull);
    }
    for (final invalid in ['0', '-1', '1.5', 'abc', 'https://evil.example']) {
      expect(
        PushTarget.parse({...payload, 'conversation_id': invalid}),
        isNull,
      );
    }
  });
}
