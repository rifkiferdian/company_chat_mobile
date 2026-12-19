class PushTarget {
  const PushTarget(this.conversationId, this.messageId, this.recipientUserId);
  final int conversationId, messageId, recipientUserId;

  static PushTarget? parse(Map<String, dynamic> data) {
    if (data['type'] != 'chat.message') return null;
    int? positive(String key) {
      final value = int.tryParse('${data[key]}');
      return value != null && value > 0 ? value : null;
    }

    final conversation = positive('conversation_id');
    final message = positive('message_id');
    final recipient = positive('recipient_user_id');
    if (conversation == null || message == null || recipient == null) {
      return null;
    }
    return PushTarget(conversation, message, recipient);
  }

  Map<String, String> toJson() => {
    'type': 'chat.message',
    'conversation_id': '$conversationId',
    'message_id': '$messageId',
    'recipient_user_id': '$recipientUserId',
  };
}
