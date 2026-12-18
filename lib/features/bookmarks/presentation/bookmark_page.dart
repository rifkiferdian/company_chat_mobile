import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';

class BookmarkPage extends StatefulWidget {
  const BookmarkPage({super.key});

  @override
  State<BookmarkPage> createState() => _BookmarkPageState();
}

class _BookmarkPageState extends State<BookmarkPage> {
  String _query = '';
  final Set<int> _removed = {};

  @override
  Widget build(BuildContext context) {
    final items = sampleBookmarks.where((item) {
      final search = _query.toLowerCase();
      return !_removed.contains(item.id) &&
          (item.message.toLowerCase().contains(search) ||
              item.sender.toLowerCase().contains(search) ||
              item.conversation.toLowerCase().contains(search));
    }).toList();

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
            onChanged: (value) => setState(() => _query = value),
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
        Expanded(
          child: items.isEmpty
              ? _EmptyBookmarks(isSearch: _query.isNotEmpty)
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _BookmarkCard(
                    item: items[index],
                    onRemove: () =>
                        setState(() => _removed.add(items[index].id)),
                  ),
                ),
        ),
      ],
    );
  }
}

class BookmarkItem {
  const BookmarkItem({
    required this.id,
    required this.sender,
    required this.initials,
    required this.conversation,
    required this.message,
    required this.date,
    required this.time,
    this.group = false,
  });
  final int id;
  final String sender;
  final String initials;
  final String conversation;
  final String message;
  final String date;
  final String time;
  final bool group;
}

const sampleBookmarks = [
  BookmarkItem(
    id: 1,
    sender: 'Dewi Nuraini',
    initials: 'DN',
    conversation: 'Tim Kasir Outlet Gejayan',
    message: 'Nota retur pagi sudah diverifikasi. Berkasnya bisa diambil di ruang admin.',
    date: '18 Des 2026',
    time: '09:42',
    group: true,
  ),
  BookmarkItem(
    id: 2,
    sender: 'Budi Santoso',
    initials: 'BS',
    conversation: 'Budi Santoso',
    message: 'Tolong cek rak promo depan kasir sebelum pergantian shift ya.',
    date: '18 Des 2026',
    time: '09:38',
  ),
  BookmarkItem(
    id: 3,
    sender: 'Siti Lestari',
    initials: 'SL',
    conversation: 'Koordinasi Stok Sudirman',
    message: 'Stok susu UHT sudah masuk. Mohon dicatat pada laporan hari ini.',
    date: '17 Des 2026',
    time: '16:15',
    group: true,
  ),
];

class _BookmarkCard extends StatelessWidget {
  const _BookmarkCard({required this.item, required this.onRemove});
  final BookmarkItem item;
  final VoidCallback onRemove;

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
        ],
      ),
    );
  }
}
