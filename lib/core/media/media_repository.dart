import 'dart:convert';
import 'dart:typed_data';

import '../../features/auth/application/session_controller.dart';
import '../network/api_client.dart';
import 'media_store.dart';
import 'platform_media_store.dart';

class MediaRepository {
  MediaRepository(this.session, this.store);
  static final _instances = Expando<MediaRepository>();
  factory MediaRepository.forSession(SessionController session) =>
      _instances[session] ??= MediaRepository(session, platformMediaStore());
  final SessionController session;
  final MediaStore store;
  final _pending = <String, Future<LocalMedia>>{};

  void _check(int epoch) {
    if (session.status != SessionStatus.signedIn ||
        session.accountEpoch != epoch) {
      throw const ApiException(
        'Sesi berubah. Silakan buka kembali percakapan.',
        status: 401,
      );
    }
  }

  Future<String> _scope(int epoch) async {
    final user = await session.requireUserId();
    _check(epoch);
    return base64Url
        .encode(
          utf8.encode(
            '${session.api.baseUrl.replaceFirst(RegExp(r'/+$'), '')}|$user',
          ),
        )
        .replaceAll('=', '');
  }

  Future<LocalMedia?> find(int id) async {
    final epoch = session.accountEpoch;
    final scope = await _scope(epoch);
    final file = await store.find(scope, id);
    _check(epoch);
    return file;
  }

  Future<LocalMedia> download(int id, String name, String mime) async {
    final epoch = session.accountEpoch;
    final scope = await _scope(epoch);
    final key = '$scope/$id/$epoch';
    final existing = _pending[key];
    if (existing != null) return existing;
    final task = _download(scope, id, name, mime, epoch);
    _pending[key] = task;
    try {
      return await task;
    } finally {
      if (identical(_pending[key], task)) _pending.remove(key);
    }
  }

  Future<LocalMedia> _download(
    String scope,
    int id,
    String name,
    String mime,
    int epoch,
  ) async {
    final cached = await store.find(scope, id);
    _check(epoch);
    if (cached != null) return cached;
    final bytes = await session.authorized(
      (token) => session.api.attachment(token, id),
    );
    _check(epoch);
    final file = await store.save(scope, id, name, mime, bytes);
    _check(epoch);
    return file;
  }

  Future<void> remember(
    int id,
    String name,
    String mime,
    Uint8List bytes,
    int epoch,
  ) async {
    _check(epoch);
    final scope = await _scope(epoch);
    await store.save(scope, id, name, mime, bytes);
  }

  Future<void> open(LocalMedia file) async {
    await _own(file);
    await store.open(file);
  }

  Future<Uint8List> read(LocalMedia file) async {
    final epoch = session.accountEpoch;
    await _own(file);
    final bytes = await store.read(file);
    _check(epoch);
    return bytes;
  }

  Future<void> remove(LocalMedia file) async {
    await _own(file);
    await store.remove(file);
  }

  Future<void> _own(LocalMedia file) async {
    if (await _scope(session.accountEpoch) != file.scope) {
      throw const ApiException('File milik akun lain.', status: 403);
    }
  }
}
