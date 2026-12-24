import 'package:material_ui/material_ui.dart';

import 'dart:async';

import '../../../app/theme.dart';
import '../../../app/session_scope.dart';
import '../../../core/network/api_client.dart';
import '../data/bookmark_repository.dart';
import '../../chat/presentation/chat_page.dart';
import '../../chat/presentation/widgets/attachment_tile.dart';

class BookmarkPage extends StatefulWidget {
  const BookmarkPage({super.key});

  @override
  State<BookmarkPage> createState() => _BookmarkPageState();
}

class _BookmarkPageState extends State<BookmarkPage> {
  String _query = '';
  List<BookmarkItem> _items = [];
  final Set<int> _removing = {};
  bool _started = false, _loading = false, _hasMore = false;
  int _generation = 0;
  String _cursor = '';
  String? _error;
  Timer? _debounce;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _generation++;
    super.dispose();
  }

  Future<void> _load({bool append = false}) async {
    if (append && (_loading || !_hasMore)) return;
    final generation = ++_generation;
    final repo = BookmarkRepository(SessionScope.of(context));
    setState(() {
      _loading = true;
      _error = null;
      if (!append) {
        _items = [];
        _hasMore = false;
        _cursor = '';
      }
    });
    try {
      final page = await repo.list(
        query: _query,
        cursor: append ? _cursor : null,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _items = append ? [..._items, ...page.items] : page.items;
        _hasMore = page.hasMore;
        _cursor = page.cursor;
      });
    } on ApiException catch (e) {
      if (mounted && generation == _generation) {
        setState(() => _error = e.message);
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = 'Bookmark belum dapat dimuat. Silakan coba lagi.',
        );
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  void _search(String value) {
    _query = value;
    _generation++;
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => _load());
  }

  Future<void> _remove(BookmarkItem item) async {
    if (_removing.contains(item.id)) return;
    final repo = BookmarkRepository(SessionScope.of(context));
    setState(() => _removing.add(item.id));
    try {
      await repo.remove(item);
      if (!mounted) return;
      _debounce?.cancel();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Bookmark dihapus.')));
      await _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bookmark gagal dihapus. Silakan coba lagi.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _removing.remove(item.id));
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = _items;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Bookmark',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.dark,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Pesan penting yang Anda simpan',
                      style: TextStyle(fontSize: 12, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              Container(
                width: 43,
                height: 43,
                decoration: BoxDecoration(
                  color: const Color(0xFFFFE8D9),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.bookmark_rounded,
                  color: Color(0xFFB94410),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 20),
          child: TextField(
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'Cari pesan tersimpan',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: Color(0xFFAA9B92),
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Color(0xFF9B877C),
              ),
              filled: true,
              fillColor: const Color(0xFFF8F6F4),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFECE5E0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: Color(0xFFECE5E0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppTheme.orange),
              ),
            ),
          ),
        ),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: [
                Text(_error!, style: const TextStyle(color: Colors.red)),
                TextButton(
                  onPressed: () => _load(append: items.isNotEmpty),
                  child: const Text('Coba lagi'),
                ),
              ],
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _load(),
            child: items.isEmpty
                ? LayoutBuilder(
                    builder: (context, constraints) => ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        if (!_loading && _error == null)
                          SizedBox(
                            height: constraints.maxHeight,
                            child: _EmptyBookmarks(isSearch: _query.isNotEmpty),
                          ),
                      ],
                    ),
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemCount: items.length + (_hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                    itemBuilder: (context, index) => index == items.length
                        ? TextButton(
                            onPressed: _loading
                                ? null
                                : () => _load(append: true),
                            child: const Text('Muat lebih banyak'),
                          )
                        : _BookmarkCard(
                            item: items[index],
                            onRemove: _removing.contains(items[index].id)
                                ? null
                                : () => _remove(items[index]),
                          ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _BookmarkCard extends StatelessWidget {
  const _BookmarkCard({required this.item, required this.onRemove});
  final BookmarkItem item;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => BookmarkDetailPage(item: item),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFF0E2D9)),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 18,
                    backgroundColor: const Color(0xFFFFE8D9),
                    child: Text(
                      item.initials,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB94410),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.sender,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.dark,
                          ),
                        ),
                        Text(
                          item.conversation,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hapus dari bookmark',
                    onPressed: onRemove,
                    icon: const Icon(
                      Icons.bookmark_rounded,
                      color: AppTheme.orange,
                      size: 22,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (item.attachment != null)
                _BookmarkAttachmentPreview(attachment: item.attachment!),
              Text(
                item.message,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  height: 1.45,
                  color: AppTheme.dark,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Icon(
                    item.group
                        ? Icons.groups_outlined
                        : Icons.person_outline_rounded,
                    size: 14,
                    color: const Color(0xFFB94410),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    item.group ? 'Grup' : 'Chat pribadi',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Color(0xFFB94410),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '${item.date} • ${item.time}',
                    style: const TextStyle(fontSize: 10, color: AppTheme.muted),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyBookmarks extends StatelessWidget {
  const _EmptyBookmarks({required this.isSearch});
  final bool isSearch;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 70,
              height: 70,
              decoration: const BoxDecoration(
                color: Color(0xFFFFE8D9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.bookmark_border_rounded,
                size: 32,
                color: Color(0xFFB94410),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              isSearch ? 'Pesan tidak ditemukan' : 'Belum ada pesan tersimpan',
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppTheme.dark,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              isSearch
                  ? 'Coba kata kunci lain.'
                  : 'Pesan yang Anda beri bintang akan muncul di sini.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
          ],
        ),
      ),
    );
  }
}

class BookmarkDetailPage extends StatelessWidget {
  const BookmarkDetailPage({super.key, required this.item});
  final BookmarkItem item;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Pesan tersimpan'),
        backgroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 22,
                backgroundColor: const Color(0xFFFFE8D9),
                child: Text(
                  item.initials,
                  style: const TextStyle(
                    color: Color(0xFFB94410),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.sender,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      item.conversation,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (item.attachment != null)
            Align(
              alignment: Alignment.centerLeft,
              child: _BookmarkAttachmentPreview(attachment: item.attachment!),
            ),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3EC),
              borderRadius: BorderRadius.circular(17),
            ),
            child: Text(
              item.message,
              style: const TextStyle(
                fontSize: 15,
                height: 1.55,
                color: AppTheme.dark,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${item.date} • ${item.time}',
            style: const TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => ChatDetailPage(
                  name: item.conversation,
                  initials: item.initials,
                  conversationId: item.conversationId,
                  isGroup: item.group,
                  initialMessageId: item.id,
                ),
              ),
            ),
            icon: const Icon(Icons.forum_outlined),
            label: const Text('Buka percakapan'),
          ),
        ],
      ),
    );
  }
}

class _BookmarkAttachmentPreview extends StatelessWidget {
  const _BookmarkAttachmentPreview({required this.attachment});
  final BookmarkAttachment attachment;

  @override
  Widget build(BuildContext context) => AttachmentTile(
    key: ValueKey(attachment.id),
    id: attachment.id,
    name: attachment.name,
    mime: attachment.mime,
    size: attachment.size,
    expiresAt: attachment.expiresAt,
    expired: attachment.expired,
    autoDownload: true,
    imageFit: BoxFit.contain,
  );
}
