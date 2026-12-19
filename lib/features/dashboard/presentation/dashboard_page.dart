import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../app/session_scope.dart';
import '../../../core/network/api_client.dart';
import '../data/dashboard_repository.dart';
import '../../announcements/presentation/announcement_page.dart';
import '../../bookmarks/presentation/bookmark_page.dart';
import '../../chat/presentation/chat_page.dart';
import '../../profile/presentation/profile_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {
  DashboardData? _data;
  String? _error;
  bool _loading = false, _loggingOut = false, _started = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    if (_loading) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await DashboardRepository(SessionScope.of(context)).load();
      if (mounted) {
        setState(() {
          _data = data;
          _unreadOverride = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () =>
              _error = 'Data dashboard tidak dapat dimuat. Silakan coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    if (_loggingOut) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Sesi perangkat ini akan ditutup.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirm != true || !mounted) return;
    setState(() => _loggingOut = true);
    try {
      await SessionScope.of(context).logout();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logout gagal. Silakan coba lagi.')),
        );
      }
    } finally {
      if (mounted) setState(() => _loggingOut = false);
    }
  }

  int _selectedTab = 0;
  int? _unreadOverride;
  int _chatInitialTab = 0;

  @override
  void reassemble() {
    super.reassemble();
    // Hot reload preserves instances created before navigation fields existed.
    // Explicit assignment also initializes those fields in a retained web State.
    _selectedTab = 0;
    _chatInitialTab = 0;
  }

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
              _Header(
                initials: _data?.initials ?? '',
                onLogout: _loggingOut ? null : _logout,
                onProfileTap: () => setState(() => _selectedTab = 4),
              ),
            Expanded(
              child: _selectedTab == 0
                  ? _homeContent()
                  : _selectedTab == 1
                  ? ChatPage(
                      key: ValueKey(_chatInitialTab),
                      initialTab: _chatInitialTab,
                      onUnreadChanged: (value) {
                        if (mounted) setState(() => _unreadOverride = value);
                      },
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
        unread: _unreadOverride ?? _data?.unread ?? 0,
        hasAnnouncements: _data?.announcements.isNotEmpty ?? false,
        selectedTab: _selectedTab,
        onSelect: (index) => setState(() => _selectedTab = index),
      ),
    );
  }

  Widget _homeContent() {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
        children: [
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  Text(_error!),
                  TextButton(onPressed: _load, child: const Text('Coba lagi')),
                ],
              ),
            ),
          if (_data != null) _WelcomeCard(data: _data!),
          const SizedBox(height: 26),
          const Text('Ringkasan hari ini', style: _sectionStyle),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _SummaryCard(
                  filled: true,
                  label: 'Belum dibaca',
                  icon: Icons.mark_unread_chat_alt_outlined,
                  count: (_unreadOverride ?? _data?.unread)?.toString() ?? '-',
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
                  count: _data?.announcements.length.toString() ?? '-',
                  unit: 'terbaru',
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
      ),
    );
  }
}

const _sectionStyle = TextStyle(
  fontSize: 16,
  fontWeight: FontWeight.w700,
  color: AppTheme.dark,
);

class _Header extends StatelessWidget {
  const _Header({
    required this.onProfileTap,
    required this.initials,
    this.onLogout,
  });
  final String initials;
  final VoidCallback? onLogout;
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
          IconButton(
            tooltip: 'Keluar dari akun',
            onPressed: onLogout,
            icon: const Icon(Icons.logout_rounded, size: 20),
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
              child: Text(
                initials,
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
  const _WelcomeCard({required this.data});
  final DashboardData data;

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
                  'Selamat datang kembali',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF9B6042),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  data.name,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.dark,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    data.employeeCode,
                    if (data.jobTitle?.isNotEmpty == true) data.jobTitle!,
                    if (data.department?.isNotEmpty == true) data.department!,
                  ].join(' · '),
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
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.storefront_outlined,
                        size: 15,
                        color: Color(0xFFB94410),
                      ),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          '${data.outlets.length} outlet penugasan',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFB94410),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (data.outlets.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      data.outlets.join(', '),
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF684D40),
                      ),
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
            child: Text(
              data.initials,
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
  const _BottomNav({
    required this.selectedTab,
    required this.onSelect,
    required this.unread,
    required this.hasAnnouncements,
  });
  final int unread;
  final bool hasAnnouncements;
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
                            if (index == 1 && unread > 0)
                              Positioned(
                                right: -11,
                                top: -5,
                                child: CircleAvatar(
                                  radius: 8,
                                  backgroundColor: AppTheme.orange,
                                  child: Text(
                                    unread > 99 ? '99+' : '$unread',
                                    style: TextStyle(
                                      fontSize: 9,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            if (index == 2 && hasAnnouncements)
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
