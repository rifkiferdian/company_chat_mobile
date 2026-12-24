import '../../auth/application/session_controller.dart';

class BookmarkItem {
  BookmarkItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      conversationId = json['conversation_id'] as int,
      sender = json['sender_name'] as String,
      conversation = json['conversation_name'] as String,
      message = json['body'] as String,
      group = json['conversation_type'] == 'GROUP',
      attachment = json['attachment'] == null
          ? null
          : BookmarkAttachment.fromJson(
              json['attachment'] as Map<String, dynamic>,
            ),
      createdAt = DateTime.parse(json['created_at'] as String).toLocal();
  final int id, conversationId;
  final String sender, conversation, message;
  final bool group;
  final DateTime createdAt;
  final BookmarkAttachment? attachment;
  String get initials => sender
      .trim()
      .split(RegExp(r'\s+'))
      .where((s) => s.isNotEmpty)
      .take(2)
      .map((s) => String.fromCharCode(s.runes.first))
      .join()
      .toUpperCase();
  String get date {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${createdAt.day} ${months[createdAt.month - 1]} ${createdAt.year}';
  }

  String get time =>
      '${createdAt.hour.toString().padLeft(2, '0')}:${createdAt.minute.toString().padLeft(2, '0')}';
}

class BookmarkAttachment {
  BookmarkAttachment.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['name'] as String,
      mime = json['mime_type'] as String,
      size = json['size'] as int? ?? 0,
      expired = json['expired'] == true,
      expiresAt = DateTime.tryParse(json['expires_at'] as String? ?? '');
  final int id, size;
  final String name, mime;
  final bool expired;
  final DateTime? expiresAt;
}

class BookmarkPageData {
  BookmarkPageData.fromJson(Map<String, dynamic> json)
    : items = (json['items'] as List)
          .map((e) => BookmarkItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      hasMore = json['has_more'] as bool,
      cursor = json['next_cursor'] as String;
  final List<BookmarkItem> items;
  final bool hasMore;
  final String cursor;
}

class BookmarkRepository {
  BookmarkRepository(this.session);
  final SessionController session;
  Future<BookmarkPageData> list({String query = '', String? cursor}) async {
    final params = {
      'q': query.trim(),
      if (cursor != null && cursor.isNotEmpty) 'cursor': cursor,
    };
    return BookmarkPageData.fromJson(
      await session.authenticated(
        'GET',
        'chat/bookmarks?${Uri(queryParameters: params).query}',
      ) as Map<String, dynamic>,
    );
  }

  Future<void> remove(BookmarkItem item) async {
    await session.authenticated(
      'PUT',
      'chat/conversations/${item.conversationId}/messages/${item.id}/flags/star',
      body: {'enabled': false},
    );
  }
}
