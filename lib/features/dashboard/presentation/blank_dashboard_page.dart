import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../announcements/presentation/announcement_page.dart';
import '../../bookmarks/presentation/bookmark_page.dart';
import '../../chat/presentation/chat_page.dart';
import '../../profile/presentation/profile_page.dart';

class BlankDashboardPage extends StatefulWidget {
  const BlankDashboardPage({super.key});

  @override
  State<BlankDashboardPage> createState() => _BlankDashboardPageState();
}

class _BlankDashboardPageState extends State<BlankDashboardPage> {
  int _selectedTab = 0;
  int _chatInitialTab = 0;

  void _openChat([int tab = 0]) => setState(() {
    _chatInitialTab = tab;
    _selectedTab = 1;
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            if (_selectedTab == 0) const _Header(),
            Expanded(
              child: _selectedTab == 0
                  ? _homeContent()
                  : _selectedTab == 1
                  ? ChatPage(
                      key: ValueKey(_chatInitialTab),
                      initialTab: _chatInitialTab,
                    )
                  : _selectedTab == 2
                  ? const AnnouncementPage()
                  : _selectedTab == 3
                  ? const BookmarkPage()
                  : const ProfilePage(),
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
                label: 'Pengumuman',
                icon: Icons.campaign_outlined,
                count: '2',
                unit: 'baru',
                footer: 'Lihat info terbaru',
              ),
            ),
          ],
        ),
        const SizedBox(height: 25),
        const Text('Akses cepat', style: _sectionStyle),
        const SizedBox(height: 11),
        Row(
          children: [
            Expanded(
              child: _QuickAccess(
                label: 'Semua Chat',
                icon: Icons.forum_rounded,
                color: const Color(0xFFFFE4D4),
                iconColor: const Color(0xFFB94410),
                onTap: _openChat,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickAccess(
                label: 'Pengumuman',
                icon: Icons.campaign_rounded,
                color: const Color(0xFFFFEBD0),
                iconColor: const Color(0xFFA76500),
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
                icon: Icons.bookmark_rounded,
                color: const Color(0xFFECE6FA),
                iconColor: const Color(0xFF7052A4),
                onTap: () => setState(() => _selectedTab = 3),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _QuickAccess(
                label: 'Cari Kontak',
                icon: Icons.person_search_rounded,
                color: const Color(0xFFDDF4EA),
                iconColor: const Color(0xFF18845D),
                onTap: () => _openChat(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Percakapan terbaru', style: _sectionStyle),
            TextButton(
              onPressed: _openChat,
              child: const Text(
                'Lihat semua',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFFB94410),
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
  const _Header();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 59,
      padding: const EdgeInsets.symmetric(horizontal: 13),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF3D5C4))),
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
              color: const Color(0xFFF46B27),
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
                  style: TextStyle(fontSize: 10, color: Color(0xFF82756E)),
                ),
              ],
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
        color: filled ? AppTheme.orange : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: filled ? null : Border.all(color: const Color(0xFFF2C9B3)),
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
                color: filled ? Colors.white : const Color(0xFFB94410),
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
              color: filled ? Colors.white : const Color(0xFFAA4C1C),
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
    required this.iconColor,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final Color color;
  final Color iconColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 86,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFF5DFD1)),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A9C4B1D),
                blurRadius: 12,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    width: 35,
                    height: 35,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(11),
                    ),
                    child: Icon(icon, size: 19, color: iconColor),
                  ),
                  const Icon(
                    Icons.arrow_outward_rounded,
                    size: 15,
                    color: Color(0xFFBA9A89),
                  ),
                ],
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.dark,
                  fontWeight: FontWeight.w700,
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
        border: Border.all(color: const Color(0xFFF2C9B3)),
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: const Color(0xFFFFE5D5),
                child: Text(
                  initials,
                  style: const TextStyle(
                    color: Color(0xFFF46B27),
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
                      ? const Color(0xFFF46B27)
                      : const Color(0xFF82756E),
                ),
              ),
              if (unread > 0) ...[
                const SizedBox(height: 5),
                CircleAvatar(
                  radius: 10,
                  backgroundColor: const Color(0xFFF46B27),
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
        border: Border(top: BorderSide(color: Color(0xFFF3D5C4))),
        boxShadow: [
          BoxShadow(
            color: Color(0x12000000),
            blurRadius: 16,
            offset: Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 64,
          child: Row(
            children: List.generate(items.length, (index) {
              final active = selectedTab == index;
              final color = active
                  ? const Color(0xFFB94410)
                  : const Color(0xFF8C7A70);
              return Expanded(
                child: InkWell(
                  onTap: () => onSelect(index),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 45,
                        height: 29,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFFFFE8D9)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Icon(items[index].$1, size: 21, color: color),
                            if (index == 1)
                              const Positioned(
                                right: -11,
                                top: -5,
                                child: CircleAvatar(
                                  radius: 8,
                                  backgroundColor: AppTheme.orange,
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
                                  backgroundColor: AppTheme.orange,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        items[index].$2,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 10,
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
