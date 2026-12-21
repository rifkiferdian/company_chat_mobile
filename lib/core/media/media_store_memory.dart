import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';

import 'media_store.dart';

MediaStore platformMediaStore() => MemoryMediaStore();

// Chrome development keeps only a bounded in-memory copy. Android uses the
// persistent app-private implementation selected by the conditional export.
class MemoryMediaStore implements MediaStore {
  final _files = <String, LocalMedia>{};
  String _key(String scope, int id) => '$scope/$id';
  @override
  Future<LocalMedia?> find(String scope, int id) async =>
      _files[_key(scope, id)];
  @override
  Future<LocalMedia> save(
    String scope,
    int id,
    String name,
    String mime,
    Uint8List bytes,
  ) async {
    if (bytes.isEmpty || bytes.length > 20 * 1024 * 1024) {
      throw StateError('Ukuran file tidak valid.');
    }
    while (_files.isNotEmpty &&
        _files.values.fold<int>(0, (n, f) => n + f.size) + bytes.length >
            64 * 1024 * 1024) {
      _files.remove(_files.keys.first);
    }
    final file = LocalMedia(
      scope: scope,
      id: id,
      name: name,
      mime: mime,
      size: bytes.length,
      bytes: Uint8List.fromList(bytes),
    );
    _files[_key(scope, id)] = file;
    return file;
  }

  @override
  Future<Uint8List> read(LocalMedia file) async => file.bytes!;
  @override
  Future<void> open(LocalMedia file) async {
    await FilePicker.saveFile(
      fileName: file.name,
      bytes: file.bytes!,
      mimeType: file.mime,
    );
  }

  @override
  Future<void> remove(LocalMedia file) async {
    _files.remove(_key(file.scope, file.id));
  }
}
