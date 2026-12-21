import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'media_store.dart';

MediaStore platformMediaStore() => PersistentMediaStore();

class PersistentMediaStore implements MediaStore {
  PersistentMediaStore({Future<Directory> Function()? directory})
    : _directory = directory ?? getApplicationSupportDirectory;
  final Future<Directory> Function() _directory;

  Future<Directory> _folder(String scope) async {
    if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(scope)) {
      throw ArgumentError('Invalid media scope');
    }
    final root = await _directory();
    final parts = <String>[];
    for (var i = 0; i < scope.length; i += 80) {
      parts.add(scope.substring(i, (i + 80).clamp(0, scope.length)));
    }
    return Directory('${root.path}/chat_media_v1/${parts.join('/')}');
  }

  @override
  Future<LocalMedia?> find(String scope, int id) async {
    if (id <= 0) return null;
    final folder = await _folder(scope);
    final meta = File('${folder.path}/$id.json');
    try {
      if (!await meta.exists() || await meta.length() > 4096) return null;
      final data =
          jsonDecode(await meta.readAsString()) as Map<String, dynamic>;
      final mime = data['mime'] as String;
      final size = data['size'] as int;
      final path = '${folder.path}/$id.${mediaExtension(mime)}';
      final file = File(path);
      if (size <= 0 ||
          size > 20 * 1024 * 1024 ||
          !await file.exists() ||
          await file.length() != size) {
        return null;
      }
      return LocalMedia(
        scope: scope,
        id: id,
        name: data['name'] as String,
        mime: mime,
        size: size,
        path: path,
      );
    } on FileSystemException {
      return null;
    } on FormatException {
      return null;
    } on TypeError {
      return null;
    }
  }

  @override
  Future<LocalMedia> save(
    String scope,
    int id,
    String name,
    String mime,
    Uint8List bytes,
  ) async {
    if (id <= 0 || bytes.isEmpty || bytes.length > 20 * 1024 * 1024) {
      throw ArgumentError('Invalid media');
    }
    final folder = await _folder(scope);
    await folder.create(recursive: true);
    final file = File('${folder.path}/$id.${mediaExtension(mime)}');
    final meta = File('${folder.path}/$id.json');
    final nonce = const Uuid().v4();
    final part = File('${file.path}.$nonce.part');
    final metaPart = File('${meta.path}.$nonce.part');
    try {
      await part.writeAsBytes(bytes, flush: true);
      await metaPart.writeAsString(
        jsonEncode({'name': name, 'mime': mime, 'size': bytes.length}),
        flush: true,
      );
      if (await file.exists()) await file.delete();
      await part.rename(file.path);
      if (await meta.exists()) await meta.delete();
      await metaPart.rename(meta.path);
      return LocalMedia(
        scope: scope,
        id: id,
        name: name,
        mime: mime,
        size: bytes.length,
        path: file.path,
      );
    } finally {
      if (await part.exists()) await part.delete();
      if (await metaPart.exists()) await metaPart.delete();
    }
  }

  @override
  Future<Uint8List> read(LocalMedia file) async {
    final stored = await find(file.scope, file.id);
    if (stored == null) throw StateError('Salinan lokal tidak ditemukan.');
    return File(stored.path!).readAsBytes();
  }

  @override
  Future<void> open(LocalMedia file) async {
    final stored = await find(file.scope, file.id);
    if (stored == null) throw StateError('Salinan lokal tidak ditemukan.');
    final result = await OpenFilex.open(
      stored.path!,
      type: stored.mime.split(';').first,
    );
    if (result.type != ResultType.done) {
      throw StateError(
        'Tidak ada aplikasi yang dapat membuka file ini. Gunakan Simpan ke Downloads.',
      );
    }
  }

  @override
  Future<void> remove(LocalMedia file) async {
    final stored = await find(file.scope, file.id);
    final folder = await _folder(file.scope);
    if (stored != null) await File(stored.path!).delete();
    final meta = File('${folder.path}/${file.id}.json');
    if (await meta.exists()) await meta.delete();
  }
}
