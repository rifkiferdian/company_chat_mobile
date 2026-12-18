import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';

class AnnouncementPage extends StatefulWidget {
  const AnnouncementPage({super.key});

  @override
  State<AnnouncementPage> createState() => _AnnouncementPageState();
}

class _AnnouncementPageState extends State<AnnouncementPage> {
  int _filter = 0;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final items = sampleAnnouncements.where((item) {
      final matchesFilter =
          _filter == 0 ||
          (_filter == 1 ? item.outlet == null : item.outlet != null);
      final search = _query.toLowerCase();
      return matchesFilter &&
          (item.title.toLowerCase().contains(search) ||
              item.summary.toLowerCase().contains(search));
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
            onChanged: (value) => setState(() => _query = value),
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
                onSelected: (_) => setState(() => _filter = index),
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
        Expanded(
          child: items.isEmpty
              ? const Center(
                  child: Text(
                    'Tidak ada pengumuman ditemukan',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 11),
                  itemBuilder: (context, index) =>
                      _AnnouncementCard(item: items[index]),
                ),
        ),
      ],
    );
  }
}

class Announcement {
  const Announcement({
    required this.title,
    required this.summary,
    required this.body,
    required this.date,
    this.outlet,
    this.newItem = false,
  });
  final String title;
  final String summary;
  final String body;
  final String date;
  final String? outlet;
  final bool newItem;
}

const sampleAnnouncements = [
  Announcement(
    title: 'Jadwal operasional akhir tahun',
    summary: 'Informasi penyesuaian jam kerja dan layanan selama periode akhir tahun.',
    body: 'Jam operasional akan disesuaikan selama periode akhir tahun. Silakan koordinasikan jadwal kerja dengan penanggung jawab outlet masing-masing.',
    date: '18 Des 2026',
    newItem: true,
  ),
  Announcement(
    title: 'Pembaruan prosedur kasir',
    summary: 'Mohon membaca panduan terbaru untuk proses tutup kasir harian.',
    body: 'Mulai pekan ini, seluruh tim kasir diminta mengikuti prosedur tutup kasir terbaru. Pastikan laporan harian sudah diperiksa sebelum pergantian shift.',
    date: '17 Des 2026',
    outlet: 'Gejayan',
    newItem: true,
  ),
  Announcement(
    title: 'Pengingat stok opname',
    summary: 'Stok opname mingguan dilaksanakan sesuai jadwal outlet.',
    body: 'Siapkan catatan stok dan laporkan selisih kepada supervisor outlet setelah proses stok opname selesai.',
    date: '15 Des 2026',
    outlet: 'Sudirman',
  ),
  Announcement(
    title: 'Selamat datang di MK Chat',
    summary: 'Satu tempat untuk informasi dan komunikasi seluruh tim.',
    body: 'Gunakan MK Chat untuk membaca pengumuman resmi dan berkomunikasi dengan rekan kerja.',
    date: '12 Des 2026',
  ),
];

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

class AnnouncementDetailPage extends StatelessWidget {
  const AnnouncementDetailPage({super.key, required this.item});
  final Announcement item;

  @override
  Widget build(BuildContext context) {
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
