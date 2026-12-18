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
            if (_selectedTab == 0)
              _Header(onProfileTap: () => setState(() => _selectedTab = 4)),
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
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
      children: [
        const _WelcomeCard(),
        const SizedBox(height: 26),
        const Text('Ringkasan hari ini', style: _sectionStyle),
        const SizedBox(height: 12),
        Row(
          children: const [
            Expanded(
              child: _SummaryCard(
                filled: true,
                label: 'Belum dibaca',
                icon: Icons.mark_unread_chat_alt_outlined,
                count: '4',
                unit: 'pesan',
                footer: 'Lihat percakapan',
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
                footer: 'Baca pengumuman',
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
  const _Header({required this.onProfileTap});
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFF2E8E1))),
      ),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: const Color(0xFFF46B27),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.forum_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'MK Chat',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: AppTheme.dark,
              ),
            ),
          ),
          InkWell(
            onTap: onProfileTap,
            borderRadius: BorderRadius.circular(15),
            child: Container(
              width: 35,
              height: 35,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: const Color(0xFFFFE8D9),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Text(
                'RK',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFFB94410),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WelcomeCard extends StatelessWidget {
  const _WelcomeCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFFF2E8), Color(0xFFFFE7D7)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFFFD8BF)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Selamat datang kembali 👋',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF9B6042),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Rina Kartika',
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.dark,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Staff Kasir • Operasional',
                  style: TextStyle(fontSize: 12, color: Color(0xFF684D40)),
                ),
                const SizedBox(height: 13),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(9),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.storefront_outlined,
                        size: 15,
                        color: Color(0xFFB94410),
                      ),
                      SizedBox(width: 5),
                      Text(
                        '2 outlet penugasan',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFB94410),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 56,
            height: 56,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppTheme.orange,
              borderRadius: BorderRadius.circular(19),
            ),
            child: const Text(
              'RK',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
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
      height: 123,
      padding: const EdgeInsets.all(15),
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
                    fontSize: 12,
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Icon(
                icon,
                size: 19,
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
                  fontSize: 28,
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
                  style: TextStyle(fontSize: 11, color: foreground),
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
              fontSize: 11,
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
