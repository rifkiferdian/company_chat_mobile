import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdfrx/pdfrx.dart';

import 'local_media_image.dart';
import 'media_repository.dart';
import 'media_store.dart';

class MediaPreviewPage extends StatefulWidget {
  const MediaPreviewPage({
    super.key,
    required this.file,
    required this.repository,
  });
  final LocalMedia file;
  final MediaRepository repository;

  @override
  State<MediaPreviewPage> createState() => _MediaPreviewPageState();
}

class _MediaPreviewPageState extends State<MediaPreviewPage> {
  final _transform = TransformationController();
  late final Future<Uint8List>? _pdfBytes;
  Offset _doubleTapPosition = Offset.zero;
  int _page = 1, _pages = 0;
  bool get _pdf => widget.file.mime == 'application/pdf';

  @override
  void initState() {
    super.initState();
    _pdfBytes = _pdf ? widget.repository.read(widget.file) : null;
  }

  @override
  void dispose() {
    _transform.dispose();
    super.dispose();
  }

  Widget _error(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.broken_image_outlined,
            color: Colors.white70,
            size: 40,
          ),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
          if (_pdf)
            TextButton(
              onPressed: () async {
                try {
                  await widget.repository.open(widget.file);
                } catch (_) {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('File belum dapat dibuka.')),
                    );
                  }
                }
              },
              child: const Text(
                'Buka di aplikasi lain',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    key: const ValueKey('media-fullscreen-preview'),
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      leading: IconButton(
        tooltip: 'Tutup preview',
        icon: const Icon(Icons.close),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        widget.file.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 14),
      ),
      actions: [
        if (!_pdf)
          IconButton(
            tooltip: 'Sesuaikan ke layar',
            icon: const Icon(Icons.fit_screen_rounded),
            onPressed: () => _transform.value = Matrix4.identity(),
          ),
      ],
    ),
    body: SafeArea(
      top: false,
      child: _pdf
          ? FutureBuilder<Uint8List>(
              future: _pdfBytes,
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return _error('PDF belum dapat dibuka. Silakan coba lagi.');
                }
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  );
                }
                return PdfViewer.data(
                  snapshot.data!,
                  useProgressiveLoading: false,
                  sourceName:
                      '${widget.file.scope}/${widget.file.id}/${widget.file.name}',
                  params: PdfViewerParams(
                    layoutStrategy: const SequentialPagesLayout(
                      fitMode: PdfFitMode.fill,
                      margin: 0,
                    ),
                    backgroundColor: const Color(0xFF161616),
                    pageDropShadow: null,
                    onViewerReady: (document, controller) {
                      if (mounted) {
                        setState(() => _pages = document.pages.length);
                      }
                    },
                    onPageChanged: (page) {
                      if (mounted && page != null) setState(() => _page = page);
                    },
                    errorBannerBuilder:
                        (context, error, stackTrace, documentRef) => _error(
                          'PDF tidak dapat ditampilkan. File mungkin rusak atau dilindungi sandi.',
                        ),
                  ),
                );
              },
            )
          : LayoutBuilder(
              builder: (context, bounds) => GestureDetector(
                onDoubleTapDown: (details) =>
                    _doubleTapPosition = details.localPosition,
                onDoubleTap: () {
                  _transform.value = _transform.value.getMaxScaleOnAxis() > 1
                      ? Matrix4.identity()
                      : (Matrix4.identity()
                          ..translateByDouble(
                            -_doubleTapPosition.dx * 1.5,
                            -_doubleTapPosition.dy * 1.5,
                            0,
                            1,
                          )
                          ..scaleByDouble(2.5, 2.5, 1, 1));
                },
                child: InteractiveViewer(
                  transformationController: _transform,
                  minScale: 1,
                  maxScale: 6,
                  child: SizedBox(
                    width: bounds.maxWidth,
                    height: bounds.maxHeight,
                    child: Image(
                      image: localMediaImage(widget.file),
                      fit: BoxFit.contain,
                      errorBuilder: (_, _, _) => _error(
                        'Foto tidak dapat dibuka. Hapus salinan lokal lalu unduh kembali jika masih tersedia.',
                      ),
                    ),
                  ),
                ),
              ),
            ),
    ),
    bottomNavigationBar: _pdf && _pages > 0
        ? SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                'Halaman $_page / $_pages',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
            ),
          )
        : null,
  );
}
