import 'dart:typed_data';

class LocalMedia {
  const LocalMedia({
    required this.scope,
    required this.id,
    required this.name,
    required this.mime,
    required this.size,
    this.path,
    this.bytes,
  });
  final String scope, name, mime;
  final int id, size;
  final String? path;
  final Uint8List? bytes;
}

abstract interface class MediaStore {
  Future<LocalMedia?> find(String scope, int id);
  Future<LocalMedia> save(
    String scope,
    int id,
    String name,
    String mime,
    Uint8List bytes,
  );
  Future<Uint8List> read(LocalMedia file);
  Future<void> open(LocalMedia file);
  Future<void> remove(LocalMedia file);
}

String mediaExtension(String mime) => switch (mime.split(';').first.trim()) {
  'image/jpeg' => 'jpg',
  'image/png' => 'png',
  'image/webp' => 'webp',
  'application/pdf' => 'pdf',
  'text/plain' => 'txt',
  'application/vnd.openxmlformats-officedocument.wordprocessingml.document' =>
    'docx',
  'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet' => 'xlsx',
  _ => 'bin',
};
