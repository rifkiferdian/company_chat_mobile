import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';

class BlankDashboardPage extends StatefulWidget {
  const BlankDashboardPage({super.key});

  @override
  State<BlankDashboardPage> createState() => _BlankDashboardPageState();
}

class _BlankDashboardPageState extends State<BlankDashboardPage> {
  int _selectedTab = 0;
  bool _darkMode = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _darkMode
          ? const Color(0xFF211813)
          : const Color(0xFFFFF9F6),
      body: SafeArea(
        child: Column(
          children: [
            _Header(
              darkMode: _darkMode,
              onThemeTap: () => setState(() => _darkMode = !_darkMode),
            ),
            Expanded(
              child: _selectedTab == 0
                  ? _homeContent()
                  : Center(
                      child: Text(
                        const [
                          'Beranda',
                          'Chat',
                          'Pengumuman',
                          'Bookmark',
                          'Profil',
                        ][_selectedTab],
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: _darkMode ? Colors.white : AppTheme.dark,
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _BottomNav(
        selectedTab: _selectedTab,
        onSelect: (index) => setState(() => _selectedTab = index),
      ),
    );
  }

  Widget _homeContent() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(13, 25, 13, 24),
      children: [
        Row(
          children: const [
            Expanded(
              child: _SummaryCard(
                filled: true,
                label: 'Belum dibaca',
                icon: Icons.mark_unread_chat_alt_outlined,
                count: '4',
                unit: 'pesan',
                footer: 'Buka & balas  →',
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _SummaryCard(
                filled: false,
                label: 'Outlet tugas',
                icon: Icons.storefront_outlined,
                count: '2',
                unit: 'outlet',
                footer: 'Sudirman    Gejayan',
              ),
            ),
          ],
        ),
        const SizedBox(height: 21),
        _NotificationCard(onTap: () => setState(() => _selectedTab = 1)),
        const SizedBox(height: 22),
        const Text('Akses cepat', style: _sectionStyle),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: _QuickAccess(
                label: 'Semua Chat',
                icon: Icons.chat_outlined,
                color: const Color(0xFFF2D5C2),
                onTap: () => setState(() => _selectedTab = 1),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickAccess(
                label: 'Info Outlet',
                icon: Icons.campaign_outlined,
                color: const Color(0xFFFFDBC3),
                onTap: () => setState(() => _selectedTab = 2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _QuickAccess(
                label: 'Bookmark',
                icon: Icons.bookmark_border_rounded,
                color: const Color(0xFFDEE6E9),
                onTap: () => setState(() => _selectedTab = 3),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickAccess(
                label: 'Cari Kontak',
                icon: Icons.people_alt_outlined,
                color: const Color(0xFF91F1B0),
                onTap: () => setState(() => _selectedTab = 1),
              ),
            ),
          ],
        ),
        const SizedBox(height: 30),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Percakapan terbaru', style: _sectionStyle),
            TextButton(
              onPressed: () => setState(() => _selectedTab = 1),
              child: const Text(
                'Lihat semua',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFFAB3900),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        const _ConversationTile(
          initials: 'TG',
          title: 'Tim Kasir Outlet Gejayan',
          preview: 'Dewi: Nota retur pagi sudah diverifikasi',
          time: '09:42',
          unread: 3,
          online: true,
        ),
        const SizedBox(height: 7),
        const _ConversationTile(
          initials: 'BS',
          title: 'Budi Santoso • Sudirman',
          preview: 'Tolong cek rak promo depan kasir ya',
          time: '09:38',
          unread: 1,
          online: true,
        ),
        const SizedBox(height: 7),
        const _ConversationTile(
          initials: 'KS',
          title: 'Koordinasi Stok Sudirman',
          preview: '✓✓  Anda: Baik, stok susu UHT sudah masuk',
          time: 'Kemarin',
          unread: 0,
          online: false,
        ),
      ],
    );
  }
}

const _sectionStyle = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w700,
  color: AppTheme.dark,
);

class _Header extends StatelessWidget {
  const _Header({required this.darkMode, required this.onThemeTap});
  final bool darkMode;
  final VoidCallback onThemeTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 59,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: const BoxDecoration(
        color: Color(0xFFFFFBF8),
        border: Border(bottom: BorderSide(color: Color(0xFFECCCBD))),
        borderRadius: BorderRadius.vertical(top: Radius.circular(14)),
        boxShadow: [
          BoxShadow(
            color: Color(0x18000000),
            blurRadius: 10,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 31,
            height: 31,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFF9E3500),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'RK',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 9),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, Rina Kartika',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.dark,
                  ),
                ),
                Text(
                  'Staff • 2 Outlet Penugasan',
                  style: TextStyle(fontSize: 10, color: Color(0xFF714F42)),
                ),
              ],
            ),
          ),
          IconButton.filledTonal(
            onPressed: onThemeTap,
            tooltip: darkMode ? 'Mode terang' : 'Mode gelap',
            icon: Icon(
              darkMode ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              size: 19,
            ),
            style: IconButton.styleFrom(
              backgroundColor: const Color(0xFFF9EBDD),
              foregroundColor: AppTheme.dark,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.filled,
    required this.label,
    required this.icon,
    required this.count,
    required this.unit,
    required this.footer,
  });
  final bool filled;
  final String label;
  final IconData icon;
  final String count;
  final String unit;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final foreground = filled ? Colors.white : AppTheme.dark;
    return Container(
      height: 109,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: filled ? const Color(0xFFA93800) : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: filled ? null : Border.all(color: const Color(0xFFF0C9BA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                icon,
                size: 17,
                color: filled ? Colors.white : const Color(0xFFAD3B08),
              ),
            ],
          ),
          const Spacer(),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                count,
                style: TextStyle(
                  fontSize: 23,
                  height: 1,
                  fontWeight: FontWeight.w700,
                  color: foreground,
                ),
              ),
              const SizedBox(width: 5),
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  unit,
                  style: TextStyle(fontSize: 10, color: foreground),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            footer,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: filled ? FontWeight.w700 : FontWeight.w500,
              color: filled ? Colors.white : const Color(0xFF8A3D1B),
            ),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 57,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF0E6),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFEEAD8B)),
      ),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 16,
            backgroundColor: Color(0xFFF2D4C2),
            child: Icon(
              Icons.notifications_active_outlined,
              color: Color(0xFFA53600),
              size: 17,
            ),
          ),
          const SizedBox(width: 9),
          const Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Pesan masuk baru',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFFA93C0B),
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Budi Santoso: Tolong cek rak promo...',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 31,
            child: FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFA93800),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              child: const Text(
                'Buka',
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAccess extends StatelessWidget {
  const _QuickAccess({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFFFFF1E8),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 61,
          padding: const EdgeInsets.symmetric(horizontal: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF0C9BA)),
          ),
          child: Row(
            children: [
              Container(
                width: 35,
                height: 35,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, size: 18, color: const Color(0xFF873109)),
              ),
              const SizedBox(width: 9),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ConversationTile extends StatelessWidget {
  const _ConversationTile({
    required this.initials,
    required this.title,
    required this.preview,
    required this.time,
    required this.unread,
    required this.online,
  });
  final String initials;
  final String title;
  final String preview;
  final String time;
  final int unread;
  final bool online;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: const Color(0xFFF0C9BA)),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: const Color(0xFFF3E6DD),
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Color(0xFFA93800),
                    fontSize: 14,
                  ),
                ),
              ),
              if (online)
                const Positioned(
                  right: -1,
                  bottom: -1,
                  child: CircleAvatar(
                    radius: 5,
                    backgroundColor: Color(0xFF13885B),
                  ),
                ),
            ],
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  preview,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 10),
                ),
              ],
            ),
          ),
          const SizedBox(width: 5),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                time,
                style: TextStyle(
                  fontSize: 10,
                  color: unread > 0
                      ? const Color(0xFFA93800)
                      : const Color(0xFF7F655B),
                ),
              ),
              if (unread > 0) ...[
                const SizedBox(height: 5),
                CircleAvatar(
                  radius: 10,
                  backgroundColor: const Color(0xFFA93800),
                  child: Text(
                    '$unread',
                    style: const TextStyle(
                      fontSize: 10,
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  const _BottomNav({required this.selectedTab, required this.onSelect});
  final int selectedTab;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    const items = [
      (Icons.home_rounded, 'Beranda'),
      (Icons.chat_bubble_outline_rounded, 'Chat'),
      (Icons.campaign_outlined, 'Pengumuman'),
      (Icons.bookmark_border_rounded, 'Bookmark'),
      (Icons.person_outline_rounded, 'Profil'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF0D8CD))),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 49,
          child: Row(
            children: List.generate(items.length, (index) {
              final active = selectedTab == index;
              final color = active
                  ? const Color(0xFFA93800)
                  : const Color(0xFF4E3027);
              return Expanded(
                child: InkWell(
                  onTap: () => onSelect(index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Icon(items[index].$1, size: 19, color: color),
                          if (index == 1)
                            const Positioned(
                              right: -9,
                              top: -4,
                              child: CircleAvatar(
                                radius: 8,
                                backgroundColor: Color(0xFFA93800),
                                child: Text(
                                  '4',
                                  style: TextStyle(
                                    fontSize: 9,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ),
                          if (index == 2)
                            const Positioned(
                              right: -5,
                              top: 0,
                              child: CircleAvatar(
                                radius: 3,
                                backgroundColor: Color(0xFFA93800),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        items[index].$2,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 9,
                          color: color,
                          fontWeight: active
                              ? FontWeight.w700
                              : FontWeight.w400,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
