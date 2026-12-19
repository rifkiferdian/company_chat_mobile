import 'package:material_ui/material_ui.dart';

import 'dart:async';

import '../../../app/theme.dart';
import '../../../app/session_scope.dart';
import '../../../core/network/api_client.dart';
import '../data/announcement_repository.dart';

class AnnouncementPage extends StatefulWidget {
  const AnnouncementPage({super.key});

  @override
  State<AnnouncementPage> createState() => _AnnouncementPageState();
}

class _AnnouncementPageState extends State<AnnouncementPage> {
  int _filter = 0;
  String _query = '';
  List<Announcement> _items = [];
  bool _started = false, _loading = false, _hasMore = false;
  int _cursor = 0, _generation = 0;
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
    final repo = AnnouncementRepository(SessionScope.of(context));
    setState(() {
      _loading = true;
      _error = null;
      if (!append) {
        _items = [];
        _hasMore = false;
        _cursor = 0;
      }
    });
    try {
      final page = await repo.list(
        query: _query,
        filter: _filter,
        before: append ? _cursor : null,
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _items = append ? [..._items, ...page.items] : page.items;
        _hasMore = page.hasMore;
        _cursor = page.cursor;
      });
    } on ApiException catch (e) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = e.status == 403
              ? 'Anda belum memiliki izin membaca pengumuman.'
              : e.message,
        );
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(
          () => _error = 'Pengumuman belum dapat dimuat. Silakan coba lagi.',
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
    _debounce?.cancel();
    // Invalidate in-flight responses immediately, before the debounce fires.
    _generation++;
    _debounce = Timer(const Duration(milliseconds: 350), () => _load());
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
                      'Pengumuman',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.dark,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Kabar penting untuk pekerjaan Anda',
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
                  Icons.campaign_outlined,
                  color: Color(0xFFB94410),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
          child: TextField(
            onChanged: _search,
            decoration: InputDecoration(
              hintText: 'Cari pengumuman',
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
        SizedBox(
          height: 40,
          child: ListView.separated(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            scrollDirection: Axis.horizontal,
            itemCount: 3,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final selected = _filter == index;
              final foreground = selected
                  ? Colors.white
                  : const Color(0xFF8F674F);
              return ChoiceChip(
                label: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      const [
                        Icons.grid_view_rounded,
                        Icons.public_rounded,
                        Icons.storefront_outlined,
                      ][index],
                      size: 16,
                      color: foreground,
                    ),
                    const SizedBox(width: 6),
                    Text(const ['Semua', 'Umum', 'Outlet saya'][index]),
                  ],
                ),
                selected: selected,
                onSelected: (_) {
                  _debounce?.cancel();
                  setState(() => _filter = index);
                  _load();
                },
                showCheckmark: false,
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
                selectedColor: AppTheme.orange,
                backgroundColor: const Color(0xFFFFF3EC),
                side: BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 18),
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
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      if (!_loading && _error == null)
                        const Center(
                          child: Text(
                            'Tidak ada pengumuman ditemukan',
                            style: TextStyle(color: AppTheme.muted),
                          ),
                        ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    itemCount: items.length + (_hasMore ? 1 : 0),
                    separatorBuilder: (_, _) => const SizedBox(height: 11),
                    itemBuilder: (context, index) => index == items.length
                        ? TextButton(
                            onPressed: _loading
                                ? null
                                : () => _load(append: true),
                            child: const Text('Muat lebih banyak'),
                          )
                        : _AnnouncementCard(item: items[index]),
                  ),
          ),
        ),
      ],
    );
  }
}

class _AnnouncementCard extends StatelessWidget {
  const _AnnouncementCard({required this.item});
  final Announcement item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => AnnouncementDetailPage(item: item),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            border: Border.all(color: const Color(0xFFF0E2D9)),
            borderRadius: BorderRadius.circular(17),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFE8D9),
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: const Icon(
                      Icons.campaign_outlined,
                      color: Color(0xFFB94410),
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      item.outlet ?? 'Semua outlet',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFFB94410),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (item.newItem)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.orange,
                        borderRadius: BorderRadius.circular(7),
                      ),
                      child: const Text(
                        'BARU',
                        style: TextStyle(
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                item.title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.dark,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                item.summary,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: AppTheme.muted,
                ),
              ),
              const SizedBox(height: 13),
              Row(
                children: [
                  const Icon(
                    Icons.calendar_today_outlined,
                    size: 13,
                    color: AppTheme.muted,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    item.date,
                    style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                  ),
                  const Spacer(),
                  const Text(
                    'Baca selengkapnya',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFB94410),
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    size: 14,
                    color: Color(0xFFB94410),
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

class AnnouncementDetailPage extends StatefulWidget {
  const AnnouncementDetailPage({super.key, required this.item});
  final Announcement item;

  @override
  State<AnnouncementDetailPage> createState() => _AnnouncementDetailPageState();
}

class _AnnouncementDetailPageState extends State<AnnouncementDetailPage> {
  Announcement? _item;
  bool _started = false, _loading = false;
  String? _error;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    if (_loading) return;
    final repo = AnnouncementRepository(SessionScope.of(context));
    setState(() {
      _loading = true;
      _error = null;
      _item = null;
    });
    try {
      final item = await repo.detail(widget.item.id);
      if (mounted) setState(() => _item = item);
    } on ApiException catch (e) {
      if (mounted) {
        setState(
          () => _error = e.status == 404
              ? 'Pengumuman tidak ditemukan atau tidak dapat diakses.'
              : e.message,
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Detail pengumuman belum dapat dimuat.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = _item ?? widget.item;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Detail pengumuman'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFFE8D9),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              item.outlet ?? 'Semua outlet',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFFB94410),
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            item.title,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppTheme.dark,
            ),
          ),
          const SizedBox(height: 9),
          Text(
            'Diterbitkan ${item.date}',
            style: const TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
          const Divider(height: 38),
          if (_loading) const Center(child: CircularProgressIndicator()),
          if (_error != null)
            Column(
              children: [
                Text(_error!, style: const TextStyle(color: Colors.red)),
                TextButton(onPressed: _load, child: const Text('Coba lagi')),
              ],
            ),
          if (_item != null)
            Text(
              item.body,
              style: const TextStyle(
                fontSize: 15,
                height: 1.65,
                color: AppTheme.dark,
              ),
            ),
        ],
      ),
    );
  }
}
