import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/session_scope.dart';
import '../../../../core/media/local_media_image.dart';
import '../../../../core/media/media_repository.dart';
import '../../../../core/media/media_store.dart';
import '../../../../core/network/api_client.dart';

class AttachmentTile extends StatefulWidget {
  const AttachmentTile({
    super.key,
    required this.id,
    required this.name,
    required this.mime,
    this.size = 0,
    this.expiresAt,
    this.expired = false,
    this.repository,
  });
  final int id, size;
  final String name, mime;
  final DateTime? expiresAt;
  final bool expired;
  final MediaRepository? repository;
  @override
  State<AttachmentTile> createState() => _AttachmentTileState();
}

class _AttachmentTileState extends State<AttachmentTile> {
  MediaRepository? _repository;
  LocalMedia? _file;
  bool _checking = true, _busy = false, _gone = false;
  bool get _image => widget.mime.startsWith('image/');
  bool get _expired =>
      _gone ||
      widget.expired ||
      (widget.expiresAt?.isBefore(DateTime.now()) ?? false);
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repository == null) {
      _repository =
          widget.repository ??
          MediaRepository.forSession(SessionScope.of(context));
      _lookup();
    }
  }

  Future<void> _lookup() async {
    try {
      final file = await _repository!.find(widget.id);
      if (mounted) setState(() => _file = file);
    } catch (_) {
      /* A local storage error must not prevent reading the chat. */
    } finally {
      if (mounted) setState(() => _checking = false);
    }
  }

  void _error(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _open() async {
    if (_busy || _checking) return;
    setState(() => _busy = true);
    try {
      var file = await _repository!.find(widget.id);
      if (file == null && _expired) {
        setState(() => _file = null);
        _error(
          'File sudah dihapus dari server dan belum diunduh di perangkat ini.',
        );
        return;
      }
      file ??= await _repository!.download(widget.id, widget.name, widget.mime);
      if (!mounted) return;
      setState(() => _file = file);
      if (_image) {
        setState(() => _busy = false);
        await showDialog<void>(
          context: context,
          builder: (_) => Dialog(
            child: SizedBox(
              width: 600,
              height: MediaQuery.sizeOf(context).height * 0.7,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: InteractiveViewer(
                      child: Image(
                        image: localMediaImage(file!),
                        errorBuilder: (_, _, _) => const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'Foto tidak dapat dibuka. Hapus salinan lokal lalu unduh kembali jika masih tersedia.',
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 0,
                    top: 0,
                    child: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      } else {
        await _repository!.open(file);
      }
    } on ApiException catch (e) {
      if (e.status == 410 && mounted) setState(() => _gone = true);
      _error(e.message);
    } catch (_) {
      _error(
        'File belum dapat dibuka. Periksa ruang penyimpanan atau gunakan Simpan ke Downloads.',
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _action(String action) async {
    final file = _file;
    if (file == null || _busy) return;
    if (action == 'remove' && _expired) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Hapus salinan perangkat?'),
          content: const Text(
            'File ini sudah tidak tersedia di server. Setelah salinan ini dihapus, file tidak dapat diunduh kembali ke perangkat ini.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Hapus'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      if (action == 'remove') {
        await _repository!.remove(file);
        if (mounted) setState(() => _file = null);
      } else {
        final bytes = await _repository!.read(file);
        if (!mounted) return;
        await FilePicker.saveFile(
          fileName: file.name.replaceAll(RegExp(r'[/\\\x00-\x1f]'), '_'),
          bytes: bytes,
          mimeType: file.mime,
        );
      }
    } catch (_) {
      _error('Penyimpanan lokal belum dapat diproses.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _size {
    final size = _file?.size ?? widget.size;
    if (size <= 0) return '';
    return size >= 1024 * 1024
        ? '${(size / (1024 * 1024)).toStringAsFixed(1)} MB'
        : '${(size / 1024).ceil()} KB';
  }

  @override
  Widget build(BuildContext context) {
    final unavailable = _file == null && _expired;
    return SizedBox(
      width: 220,
      child: Container(
        margin: const EdgeInsets.only(bottom: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F5F2),
          borderRadius: BorderRadius.circular(10),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_image)
              InkWell(
                onTap: _busy || _checking ? null : _open,
                child: SizedBox(
                  height: 155,
                  child: _file != null
                      ? Image(
                          image: ResizeImage(
                            localMediaImage(_file!),
                            width: 660,
                            height: 465,
                            policy: ResizeImagePolicy.fit,
                          ),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Center(
                            child: Icon(Icons.broken_image_outlined, size: 40),
                          ),
                        )
                      : Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                unavailable
                                    ? Icons.image_not_supported_outlined
                                    : Icons.image_outlined,
                                size: 40,
                                color: const Color(0xFFAA8B77),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                unavailable
                                    ? 'Foto tidak tersedia'
                                    : 'Ketuk untuk mengunduh',
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Color(0xFF6B584B),
                                ),
                              ),
                            ],
                          ),
                        ),
                ),
              ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 6, 2, 6),
              child: Row(
                children: [
                  if (!_image)
                    const Padding(
                      padding: EdgeInsets.only(right: 8),
                      child: Icon(
                        Icons.insert_drive_file_outlined,
                        color: Color(0xFFB94410),
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFF33271F),
                          ),
                        ),
                        Text(
                          [
                            if (_size.isNotEmpty) _size,
                            _file != null
                                ? 'Di perangkat'
                                : unavailable
                                ? 'Sudah dihapus dari server'
                                : 'Belum diunduh',
                          ].join(' • '),
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF756256),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_busy || _checking)
                    const Padding(
                      padding: EdgeInsets.all(10),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  else if (_file == null && !unavailable)
                    IconButton(
                      key: ValueKey('download-attachment-${widget.id}'),
                      tooltip: 'Unduh',
                      onPressed: _open,
                      icon: const Icon(
                        Icons.download_rounded,
                        color: Color(0xFFB94410),
                      ),
                    )
                  else if (_file != null) ...[
                    IconButton(
                      tooltip: 'Buka',
                      onPressed: _open,
                      icon: const Icon(
                        Icons.open_in_new_rounded,
                        size: 20,
                        color: Color(0xFFB94410),
                      ),
                    ),
                    PopupMenuButton<String>(
                      padding: EdgeInsets.zero,
                      iconSize: 18,
                      onSelected: _action,
                      itemBuilder: (_) => const [
                        PopupMenuItem(
                          value: 'export',
                          child: Text('Simpan ke Downloads'),
                        ),
                        PopupMenuItem(
                          value: 'remove',
                          child: Text('Hapus dari perangkat'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
