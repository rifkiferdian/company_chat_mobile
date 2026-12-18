import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';

class ConversationInfoPage extends StatefulWidget {
  const ConversationInfoPage({
    super.key,
    required this.name,
    required this.initials,
    required this.isGroup,
    this.department,
    this.position,
    this.online = false,
  });

  final String name;
  final String initials;
  final bool isGroup;
  final String? department;
  final String? position;
  final bool online;

  @override
  State<ConversationInfoPage> createState() => _ConversationInfoPageState();
}

class _ConversationInfoPageState extends State<ConversationInfoPage> {
  int _sharedTab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.isGroup ? 'Info grup' : 'Info kontak'),
        backgroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 110),
        children: [
          Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: const Color(0xFFFFE8D9),
              child: widget.isGroup
                  ? const Icon(
                      Icons.groups_rounded,
                      size: 44,
                      color: Color(0xFFB94410),
                    )
                  : Text(
                      widget.initials,
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFB94410),
                      ),
                    ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            widget.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w800,
              color: AppTheme.dark,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            widget.isGroup
                ? 'Grup kerja'
                : (widget.online ? 'Online' : 'Offline'),
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: widget.online && !widget.isGroup
                  ? const Color(0xFF16845B)
                  : AppTheme.muted,
            ),
          ),
          const SizedBox(height: 25),
          _section(
            title: widget.isGroup ? 'Tentang grup' : 'Informasi staff',
            child: widget.isGroup
                ? const Column(
                    children: [
                      _InfoLine(
                        icon: Icons.info_outline_rounded,
                        title: 'Deskripsi',
                        value: 'Koordinasi dan informasi pekerjaan tim.',
                      ),
                      Divider(height: 1),
                      _InfoLine(
                        icon: Icons.calendar_today_outlined,
                        title: 'Dibuat',
                        value: '12 Desember 2026',
                      ),
                    ],
                  )
                : Column(
                    children: [
                      _InfoLine(
                        icon: Icons.apartment_outlined,
                        title: 'Departemen',
                        value: widget.department ?? 'Belum tersedia',
                      ),
                      const Divider(height: 1),
                      _InfoLine(
                        icon: Icons.work_outline_rounded,
                        title: 'Jabatan',
                        value: widget.position ?? 'Belum tersedia',
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 23),
          const Text(
            'Dibagikan dalam percakapan',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppTheme.dark,
            ),
          ),
          const SizedBox(height: 11),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF9F7F5),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: List.generate(3, (index) {
                final selected = _sharedTab == index;
                return Expanded(
                  child: InkWell(
                    onTap: () => setState(() => _sharedTab = index),
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      height: 42,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? const Color(0xFFFFE8D9)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Text(
                        const ['Media', 'Tautan', 'Dokumen'][index],
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: selected
                              ? const Color(0xFFB94410)
                              : AppTheme.muted,
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 13),
          Container(
            height: 104,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFFF0E2D9)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  const [
                    Icons.photo_library_outlined,
                    Icons.link_rounded,
                    Icons.description_outlined,
                  ][_sharedTab],
                  color: const Color(0xFFC4A491),
                  size: 27,
                ),
                const SizedBox(height: 7),
                Text(
                  'Belum ada ${const ['media', 'tautan', 'dokumen'][_sharedTab]} dibagikan',
                  style: const TextStyle(fontSize: 11, color: AppTheme.muted),
                ),
              ],
            ),
          ),
          if (widget.isGroup) ...[
            const SizedBox(height: 24),
            const Text(
              'Anggota grup',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: AppTheme.dark,
              ),
            ),
            const SizedBox(height: 10),
            _section(
              title: '',
              child: const Column(
                children: [
                  _MemberRow(
                    initials: 'RK',
                    name: 'Rina Kartika',
                    role: 'Anda',
                  ),
                  Divider(height: 1),
                  _MemberRow(
                    initials: 'DN',
                    name: 'Dewi Nuraini',
                    role: 'Admin grup',
                  ),
                  Divider(height: 1),
                  _MemberRow(
                    initials: 'BS',
                    name: 'Budi Santoso',
                    role: 'Anggota',
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _section({required String title, required Widget child}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      if (title.isNotEmpty) ...[
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppTheme.dark,
          ),
        ),
        const SizedBox(height: 11),
      ],
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 15),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFF0E2D9)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      ),
    ],
  );
}

class _InfoLine extends StatelessWidget {
  const _InfoLine({
    required this.icon,
    required this.title,
    required this.value,
  });
  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Row(
      children: [
        Icon(icon, color: const Color(0xFFB94410), size: 20),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(fontSize: 11, color: AppTheme.muted),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.dark,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _MemberRow extends StatelessWidget {
  const _MemberRow({
    required this.initials,
    required this.name,
    required this.role,
  });
  final String initials;
  final String name;
  final String role;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 11),
    child: Row(
      children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: const Color(0xFFFFE8D9),
          child: Text(
            initials,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFFB94410),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Text(
            name,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
        ),
        Text(role, style: const TextStyle(fontSize: 11, color: AppTheme.muted)),
      ],
    ),
  );
}
