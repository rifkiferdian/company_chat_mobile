import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import '../../../app/session_scope.dart';
import '../data/chat_repository.dart';

import 'package:flutter/services.dart';

import '../../../core/media/media_repository.dart';
import '../../../core/media/local_media_image.dart';
import '../../../core/network/api_client.dart';

import '../../../core/widgets/staff_avatar.dart';

class ConversationInfoPage extends StatefulWidget {
  const ConversationInfoPage({
    super.key,
    required this.name,
    required this.initials,
    required this.isGroup,
    required this.conversationId,
    this.avatarUserId,
    this.department,
    this.position,
    this.online = false,
  });

  final String name;
  final int conversationId;
  final int? avatarUserId;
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
  bool _started = false, _loading = false;
  String? _error;
  Map<String, dynamic>? _group;
  List<Map<String, dynamic>> _shared = [];
  int _generation = 0;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final repo = ChatRepository(SessionScope.of(context));
    setState(() {
      _loading = true;
      _error = null;
      _shared = [];
    });
    try {
      final shared = await repo.shared(
        widget.conversationId,
        ['media', 'links', 'docs'][_sharedTab],
      );
      final group = widget.isGroup
          ? await repo.group(widget.conversationId)
          : null;
      if (mounted && generation == _generation) {
        setState(() {
          _shared = shared;
          _group = group;
        });
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = 'Informasi percakapan belum dapat dimuat.');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _openShared(Map<String, dynamic> item) async {
    final repo = ChatRepository(SessionScope.of(context));
    try {
      if (_sharedTab == 1) {
        await Clipboard.setData(ClipboardData(text: item['url'] as String));
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Tautan disalin.')));
        }
        return;
      }
      final path = Uri.parse(item['url'] as String).path;
      if (!RegExp(r'^/api/v1/chat/attachments/\d+$').hasMatch(path)) return;
      final media = MediaRepository.forSession(repo.session);
      final file = await media.download(
        int.parse(path.split('/').last),
        item['name'] as String? ?? 'Lampiran',
        item['mime_type'] as String? ?? 'application/octet-stream',
      );
      if (!mounted) return;
      if (_sharedTab == 0) {
        await showDialog<void>(
          context: context,
          builder: (_) => Dialog(
            child: InteractiveViewer(
              child: Image(
                image: localMediaImage(file),
                errorBuilder: (_, _, _) => const Text('Foto tidak valid.'),
              ),
            ),
          ),
        );
      } else {
        await media.open(file);
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Item tidak dapat dibuka.')),
        );
      }
    }
  }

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
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Column(
              children: [
                Text(_error!),
                TextButton(onPressed: _load, child: const Text('Coba lagi')),
              ],
            ),
          Center(
            child: StaffAvatar(
              userId: widget.avatarUserId,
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
                ? Column(
                    children: [
                      _InfoLine(
                        icon: Icons.info_outline_rounded,
                        title: 'Deskripsi',
                        value: _group?['description'] as String? ?? '-',
                      ),
                      Divider(height: 1),
                      _InfoLine(
                        icon: Icons.calendar_today_outlined,
                        title: 'Anggota',
                        value: '${(_group?['members'] as List?)?.length ?? 0}',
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
                    onTap: () {
                      setState(() => _sharedTab = index);
                      _load();
                    },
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
            child: _shared.isNotEmpty
                ? ListView(
                    children: _shared
                        .map(
                          (item) => ListTile(
                            dense: true,
                            title: Text(
                              item['name'] as String,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => _openShared(item),
                          ),
                        )
                        .toList(),
                  )
                : Column(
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
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppTheme.muted,
                        ),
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
              child: Column(
                children: [
                  for (final member in (_group?['members'] as List? ?? []))
                    _MemberRow(
                      initials: initialsOf(member['name'] as String),
                      name: member['name'] as String,
                      role: member['role'] as String,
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
