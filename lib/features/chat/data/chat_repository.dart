import 'dart:typed_data';

import 'package:uuid/uuid.dart';

import '../../../core/network/api_client.dart';
import '../../../core/media/media_repository.dart';
import '../../auth/application/session_controller.dart';

String initialsOf(String name) => name
    .trim()
    .split(RegExp(r'\s+'))
    .where((p) => p.isNotEmpty)
    .take(2)
    .map((p) => String.fromCharCode(p.runes.first))
    .join()
    .toUpperCase();

class ChatMessage {
  ChatMessage({
    required this.id,
    required this.text,
    this.senderId = 0,
    this.senderName = '',
    this.clientId = '',
    DateTime? createdAt,
    this.replyId,
    this.replyTo,
    this.attachmentId,
    this.fileName,
    this.mime,
    this.imageBytes,
    this.fileSize = 0,
    this.fileExpiresAt,
    this.fileExpired = false,
    this.failed = false,
    this.pending = false,
  }) : createdAt = createdAt ?? DateTime.now();
  factory ChatMessage.fromJson(Map<String, dynamic> j) {
    final a = j['attachment'] as Map<String, dynamic>?;
    return ChatMessage(
      id: j['id'] as int,
      text: j['body'] as String,
      senderId: j['sender_id'] as int,
      senderName: j['sender_name'] as String? ?? '',
      clientId: j['client_message_id'] as String,
      createdAt: DateTime.parse(j['created_at'] as String).toLocal(),
      replyId: j['reply_to_message_id'] as int?,
      replyTo: j['reply_body'] as String?,
      attachmentId: a?['id'] as int?,
      fileName: a?['name'] as String?,
      mime: a?['mime_type'] as String?,
      fileSize: a?['size'] as int? ?? 0,
      fileExpiresAt: DateTime.tryParse(a?['expires_at'] as String? ?? ''),
      fileExpired: a?['expired'] == true,
    );
  }
  final int id, senderId;
  final String text, senderName, clientId;
  final DateTime createdAt;
  final int? replyId, attachmentId;
  final String? replyTo, fileName, mime;
  final Uint8List? imageBytes;
  final int fileSize;
  final DateTime? fileExpiresAt;
  final bool fileExpired;
  bool pending, failed;
  bool get isFile => attachmentId != null;
}

class ChatRepository {
  ChatRepository(this.session);
  final SessionController session;
  Future<ChatMessage> edit(int cid, int mid, String text) async =>
      ChatMessage.fromJson(
        await session.authenticated(
          'PATCH',
          'chat/conversations/$cid/messages/$mid',
          body: {'body': text},
        ) as Map<String, dynamic>,
      );
  Future<List<Map<String, dynamic>>> _list(String path) async =>
      (await session.authenticated('GET', path) as List)
          .cast<Map<String, dynamic>>();
  Future<List<Map<String, dynamic>>> people([String query = '']) =>
      _list('chat/people?${Uri(queryParameters: {'q': query}).query}');
  Future<List<Map<String, dynamic>>> conversations() =>
      _list('chat/conversations');
  Future<List<Map<String, dynamic>>> unread() => _list('chat/unread');
  Future<Map<String, dynamic>> me() async =>
      (await session.authenticated('GET', 'auth/me')
              as Map<String, dynamic>)['user']
          as Map<String, dynamic>;
  Future<int> direct(int userId) async =>
      (await session.authenticated(
            'POST',
            'chat/direct',
            body: {'user_id': userId},
          ) as Map<String, dynamic>)['id']
          as int;
  Future<int> createGroup(String name, List<int> members) async =>
      (await session.authenticated(
            'POST',
            'chat/groups',
            body: {'name': name, 'member_ids': members, 'description': ''},
          ) as Map<String, dynamic>)['id']
          as int;
  Future<List<ChatMessage>> history(
    int cid, {
    int? before,
  }) async => (await _list(
    'chat/conversations/$cid/messages${before == null ? '' : '?before_id=$before'}',
  )).map(ChatMessage.fromJson).toList();
  Future<ChatMessage> send(int cid, ChatMessage m) async =>
      ChatMessage.fromJson(
        await session.authenticated(
          'POST',
          'chat/conversations/$cid/messages',
          body: {
            'client_message_id': m.clientId,
            'body': m.text,
            if (m.replyId != null) 'reply_to_message_id': m.replyId,
          },
        ) as Map<String, dynamic>,
      );
  Future<void> read(int cid, int mid) async {
    await session.authenticated(
      'POST',
      'chat/conversations/$cid/read',
      body: {'last_message_id': mid},
    );
  }

  Future<List<Map<String, dynamic>>> saved(int cid) =>
      _list('chat/conversations/$cid/saved');
  Future<void> flag(int cid, int mid, String kind, bool enabled) async {
    await session.authenticated(
      'PUT',
      'chat/conversations/$cid/messages/$mid/flags/$kind',
      body: {'enabled': enabled},
    );
  }

  Future<void> forward(int cid, int mid, int userId) async {
    await session.authenticated(
      'POST',
      'chat/conversations/$cid/messages/$mid/forward',
      body: {'user_id': userId, 'client_message_id': const Uuid().v4()},
    );
  }

  Future<Map<String, dynamic>> group(int cid) async =>
      await session.authenticated('GET', 'chat/groups/$cid')
          as Map<String, dynamic>;
  Future<List<Map<String, dynamic>>> shared(int cid, String kind) =>
      _list('chat/conversations/$cid/shared?kind=$kind');
  Future<int> receipt(int cid) async =>
      (await session.authenticated('GET', 'chat/conversations/$cid/receipts')
              as Map<String, dynamic>)['last_read_message_id']
          as int;
  Future<Set<int>> online(List<int> ids) async {
    if (ids.isEmpty) return {};
    final data = await session.authenticated(
      'GET',
      'chat/presence?ids=${ids.take(200).join(',')}',
    ) as Map<String, dynamic>;
    return (data['online_user_ids'] as List).cast<int>().toSet();
  }

  Future<ChatMessage> upload(int cid, Uint8List bytes, String name) async {
    if (bytes.isEmpty || bytes.length > 20 * 1024 * 1024) {
      throw const ApiException('Lampiran maksimal 20 MB.');
    }
    if (!{
      'jpg',
      'jpeg',
      'png',
      'webp',
      'pdf',
      'txt',
      'docx',
      'xlsx',
    }.contains(name.split('.').last.toLowerCase())) {
      throw const ApiException('Jenis file tidak didukung.');
    }
    final uuid = const Uuid().v4();
    final epoch = session.accountEpoch;
    final message = ChatMessage.fromJson(
      await session.authorized(
        (token) => session.api.uploadChat(token, cid, uuid, bytes, name),
      ) as Map<String, dynamic>,
    );
    if (message.attachmentId != null && epoch == session.accountEpoch) {
      try {
        await MediaRepository.forSession(session).remember(
          message.attachmentId!,
          message.fileName ?? name,
          message.mime ?? 'application/octet-stream',
          bytes,
          epoch,
        );
      } catch (_) {
        // The message is already committed: a failed local save must not report
        // the send as failed or resend the attachment. It can be downloaded later.
      }
    }
    return message;
  }

  Future<Uint8List> attachment(int id) =>
      session.authorized((token) => session.api.attachment(token, id));
}
