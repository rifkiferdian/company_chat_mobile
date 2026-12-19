import 'package:flutter/foundation.dart';

import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../core/network/api_client.dart';
import '../data/chat_repository.dart';
import '../data/chat_realtime.dart';

class ConversationController extends ChangeNotifier {
  ConversationController(this.repo, this.id, {required this.group});
  final ChatRepository repo;
  final int id;
  final bool group;
  List<ChatMessage> messages = [];
  Set<int> starred = {};
  ChatMessage? pinned;
  int userId = 0, peerRead = 0;
  bool loading = false, hasMore = false, disposed = false;
  bool failedOlder = false;
  String? error;
  ChatRealtime? _realtime;
  int _localId = 0;
  Completer<void>? _loadDone;
  void _changed() {
    if (!disposed) notifyListeners();
  }

  Future<void> start({bool realtime = true}) async {
    await load();
    if (realtime && !disposed) {
      _realtime = ChatRealtime(repo.session, handleEvent);
      _realtime!.connect();
    }
  }

  Future<void> load({bool older = false}) async {
    if (loading || disposed) return;
    if (older && !hasMore) return;
    final done = Completer<void>();
    _loadDone = done;
    loading = true;
    failedOlder = false;
    error = null;
    _changed();
    try {
      if (userId == 0) userId = (await repo.me())['id'] as int;
      final confirmed = messages.where((m) => m.id > 0).toList();
      final page = await repo.history(
        id,
        before: older && confirmed.isNotEmpty ? confirmed.first.id : null,
      );
      if (disposed) return;
      if (older || confirmed.isEmpty) hasMore = page.length == 50;
      for (final m in page) {
        _merge(m);
      }
      if (!older && confirmed.isNotEmpty) {
        var batch = page;
        final previousLatest = confirmed.last.id;
        while (!disposed &&
            batch.length == 50 &&
            batch.last.id > previousLatest) {
          batch = await repo.history(id, before: batch.last.id);
          for (final message in batch) {
            _merge(message);
          }
        }
      }
      await loadSaved();
      if (!group) peerRead = await repo.receipt(id);
    } on ApiException catch (e) {
      failedOlder = older;
      error = e.message;
    } catch (_) {
      failedOlder = older;
      error = 'Percakapan belum dapat dimuat. Silakan coba lagi.';
    } finally {
      loading = false;
      _changed();
      if (!done.isCompleted) done.complete();
      if (identical(_loadDone, done)) _loadDone = null;
    }
  }

  Future<bool> ensureMessageLoaded(int messageId) async {
    while (!disposed) {
      if (messages.any((message) => message.id == messageId)) return true;
      if (loading) {
        await _loadDone?.future;
        continue;
      }
      if (!hasMore) return false;
      final oldest = messages
          .where((message) => message.id > 0)
          .firstOrNull
          ?.id;
      if (oldest != null && oldest < messageId) return false;
      await load(older: true);
      if (error != null) throw ApiException(error!);
      if (!messages.any((message) => message.id == messageId) &&
          messages.where((message) => message.id > 0).firstOrNull?.id ==
              oldest) {
        return false;
      }
    }
    return false;
  }

  void _merge(ChatMessage message) {
    messages.removeWhere(
      (m) =>
          m.id == message.id ||
          (message.clientId.isNotEmpty && m.clientId == message.clientId),
    );
    messages.add(message);
    messages.sort((a, b) {
      if (a.id <= 0 || b.id <= 0) return a.createdAt.compareTo(b.createdAt);
      return a.id.compareTo(b.id);
    });
  }

  void handleEvent(Map<String, dynamic> event) {
    if (disposed) return;
    final type = event['type'];
    if (type == 'connected') {
      load();
      return;
    }
    final j = event['message'];
    if (j is! Map<String, dynamic> || j['conversation_id'] != id) return;
    if (type == 'message.created' || type == 'message.updated') {
      try {
        _merge(ChatMessage.fromJson(j));
        _changed();
      } catch (_) {
        load();
      }
    } else if (type == 'message.flags') {
      loadSaved().catchError((Object _) {
        error = 'Status pesan belum dapat dimuat.';
        _changed();
      });
    } else if (type == 'conversation.read' && j['sender_id'] != userId) {
      peerRead = (j['id'] as int) > peerRead ? j['id'] as int : peerRead;
      _changed();
    } else if (type == 'conversation.changed') {
      load();
    }
  }

  Future<void> loadSaved() async {
    final saved = await repo.saved(id);
    if (disposed) return;
    starred = {
      for (final item in saved)
        if (item['starred'] == true) item['id'] as int,
    };
    pinned = null;
    for (final item in saved) {
      if (item['pinned'] == true) {
        pinned = ChatMessage(
          id: item['id'] as int,
          text: item['body'] as String,
        );
        break;
      }
    }
    _changed();
  }

  Future<void> send(String text, {ChatMessage? reply}) async {
    if (userId == 0) {
      throw const ApiException('Tunggu percakapan selesai dimuat.');
    }
    if (text.trim().isEmpty || text.runes.length > 4000) {
      throw const ApiException('Pesan wajib diisi, maksimal 4000 karakter.');
    }
    final message = ChatMessage(
      id: --_localId,
      text: text.trim(),
      senderId: userId,
      clientId: const Uuid().v4(),
      replyId: reply?.id,
      replyTo: reply?.text,
      pending: true,
    );
    messages.add(message);
    _changed();
    await retry(message);
  }

  Future<void> retry(ChatMessage message) async {
    message.pending = true;
    message.failed = false;
    _changed();
    try {
      final saved = await repo.send(id, message);
      if (!disposed) _merge(saved);
    } catch (_) {
      if (!disposed) {
        message.pending = false;
        message.failed = true;
      }
    }
    _changed();
  }

  Future<void> upload(Uint8List bytes, String name) async {
    final message = await repo.upload(id, bytes, name);
    if (!disposed) {
      _merge(message);
      _changed();
    }
  }

  Future<void> flag(ChatMessage message, String kind, bool enabled) async {
    await repo.flag(id, message.id, kind, enabled);
    await loadSaved();
  }

  Future<void> edit(ChatMessage message, String text) async {
    final updated = await repo.edit(id, message.id, text);
    if (!disposed) {
      _merge(updated);
      _changed();
    }
  }

  @override
  void dispose() {
    disposed = true;
    if (_loadDone?.isCompleted == false) _loadDone!.complete();
    _realtime?.dispose();
    super.dispose();
  }
}
