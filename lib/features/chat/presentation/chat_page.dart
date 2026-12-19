import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import 'dart:async';

import '../../../app/theme.dart';
import '../../../app/session_scope.dart';
import '../../../core/network/api_client.dart';
import '../../../core/widgets/staff_avatar.dart';
import '../data/chat_repository.dart';
import '../data/chat_realtime.dart';
import '../application/conversation_controller.dart';
import 'conversation_info_page.dart';
import 'widgets/compact_message_text.dart';

import 'package:scroll_to_index/scroll_to_index.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({
    super.key,
    this.initialTab = 0,
    this.realtimeFactory,
    this.onUnreadChanged,
  });

  final int initialTab;
  final RealtimeFactory? realtimeFactory;
  final ValueChanged<int>? onUnreadChanged;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late int _tab = widget.initialTab;
  String _query = '';
  final _searchController = TextEditingController();
  List<_ChatItem> _conversations = [], _contacts = [];
  List<_ChatItem> get _groups =>
      _conversations.where((item) => item.group).toList();
  bool _started = false, _loading = false;
  int _generation = 0;
  String? _error;
  Timer? _debounce;
  ChatRealtime? _realtime;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
      _realtime = (widget.realtimeFactory ?? ChatRealtime.new)(
        SessionScope.of(context),
        (_) {
          _debounce?.cancel();
          _debounce = Timer(const Duration(milliseconds: 350), _load);
        },
      );
      _realtime!.connect();
    }
  }

  Future<void> _load() async {
    final generation = ++_generation;
    final repo = ChatRepository(SessionScope.of(context));
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final values = await Future.wait([
        repo.conversations(),
        repo.unread(),
        repo.people(_tab == 2 ? _query : ''),
      ]);
      final unread = {
        for (final item in values[1])
          item['conversation_id'] as int: item['count'] as int,
      };
      final online = await repo.online(
        values[2].map((p) => p['id'] as int).toList(),
      );
      if (!mounted || generation != _generation) return;
      setState(() {
        _contacts = values[2]
            .map((p) => _ChatItem.person(p, online: online.contains(p['id'])))
            .toList();
        _conversations = values[0].map((c) {
          final peer = c['peer'] as Map<String, dynamic>;
          return _ChatItem(
            initialsOf(peer['name'] as String),
            peer['name'] as String,
            c['preview'] as String,
            '',
            id: c['id'] as int,
            userId: peer['id'] as int,
            unread: unread[c['id']] ?? 0,
            group: c['type'] == 'GROUP',
            department: peer['department_name'] as String?,
            position: peer['job_title'] as String?,
            online: online.contains(peer['id']),
            hasAvatar: peer['avatar_url'] != null,
          );
        }).toList();
      });
      widget.onUnreadChanged?.call(
        unread.values.fold(0, (sum, count) => sum + count),
      );
    } on ApiException catch (e) {
      if (mounted && generation == _generation) {
        setState(() => _error = e.message);
      }
    } catch (_) {
      if (mounted && generation == _generation) {
        setState(() => _error = 'Daftar chat belum dapat dimuat.');
      }
    } finally {
      if (mounted && generation == _generation) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _open(_ChatItem item) async {
    try {
      final id =
          item.id ??
          await ChatRepository(SessionScope.of(context)).direct(item.userId!);
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          settings: RouteSettings(name: 'chat/$id'),
          builder: (_) => ChatDetailPage(
            conversationId: id,
            name: item.name,
            initials: item.initials,
            staffInfo: item.group ? null : item.staffInfo,
            isGroup: item.group,
            department: item.department,
            position: item.position,
            online: item.online,
            avatarUserId: item.hasAvatar ? item.userId : null,
          ),
        ),
      );
      if (mounted) _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  Future<void> _createGroup() async {
    final name = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const CreateGroupPage()));
    if (!mounted || name == null) return;
    setState(() {
      _tab = 1;
      _query = '';
      _searchController.clear();
    });
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    _realtime?.dispose();
    _generation++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = switch (_tab) {
      0 => _conversations,
      1 => _groups,
      _ => _contacts,
    };
    final filtered = data
        .where(
          (item) =>
              item.name.toLowerCase().contains(_query.toLowerCase()) ||
              item.subtitle.toLowerCase().contains(_query.toLowerCase()) ||
              item.staffInfo.toLowerCase().contains(_query.toLowerCase()),
        )
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 19, 20, 0),
          child: Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Chat',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.dark,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Tetap terhubung dengan tim Anda',
                      style: TextStyle(fontSize: 12, color: AppTheme.muted),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                onPressed: _tab == 1
                    ? _createGroup
                    : () {
                        setState(() => _tab = 2);
                        _load();
                      },
                tooltip: _tab == 1 ? 'Buat grup' : 'Cari kontak',
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFFFFE8D9),
                  foregroundColor: const Color(0xFFB94410),
                  minimumSize: const Size(42, 42),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                icon: Icon(
                  _tab == 1 ? Icons.group_add_outlined : Icons.edit_square,
                  size: 20,
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 15),
          child: TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() => _query = value);
              _debounce?.cancel();
              _debounce = Timer(const Duration(milliseconds: 350), _load);
            },
            decoration: InputDecoration(
              hintText: _tab == 2
                  ? 'Cari nama atau kode pegawai'
                  : 'Cari percakapan',
              hintStyle: const TextStyle(
                fontSize: 13,
                color: Color(0xFFAA9B92),
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: Color(0xFF9B877C),
              ),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                        _load();
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: const Color(0xFFF8F6F4),
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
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
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: List.generate(3, (index) {
              final selected = _tab == index;
              final label = const ['Percakapan', 'Grup', 'Kontak'][index];
              final icon = const [
                Icons.chat_bubble_outline_rounded,
                Icons.groups_outlined,
                Icons.people_outline_rounded,
              ][index];
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(right: index == 2 ? 0 : 7),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _tab = index;
                        _query = '';
                        _searchController.clear();
                      });
                      _load();
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      height: 38,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? AppTheme.orange
                            : const Color(0xFFFFF3EC),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            icon,
                            size: 15,
                            color: selected
                                ? Colors.white
                                : const Color(0xFF9D6042),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF9D6042),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 17),
        if (_loading) const LinearProgressIndicator(),
        if (_error != null)
          Column(
            children: [
              Text(_error!),
              TextButton(onPressed: _load, child: const Text('Coba lagi')),
            ],
          ),
        if (_tab == 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 13),
            child: SizedBox(
              width: double.infinity,
              height: 43,
              child: OutlinedButton.icon(
                onPressed: _createGroup,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Buat grup baru'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFFB94410),
                  side: const BorderSide(color: Color(0xFFF2C9B3)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: filtered.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const Center(
                        child: Text(
                          'Tidak ada hasil yang ditemukan',
                          style: TextStyle(color: AppTheme.muted),
                        ),
                      ),
                    ],
                  )
                : ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 3,
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const Divider(
                      height: 1,
                      indent: 62,
                      color: Color(0xFFF0EAE5),
                    ),
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return _ChatRow(item: item, onTap: () => _open(item));
                    },
                  ),
          ),
        ),
      ],
    );
  }
}

class CreateGroupPage extends StatefulWidget {
  const CreateGroupPage({super.key});

  @override
  State<CreateGroupPage> createState() => _CreateGroupPageState();
}

class _CreateGroupPageState extends State<CreateGroupPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final Set<int> _selected = {};
  List<_ChatItem> _contacts = [];
  bool _started = false, _busy = false;
  String? _error;
  Timer? _searchTimer;
  int _generation = 0;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _loadPeople('');
    }
  }

  Future<void> _loadPeople(String query) async {
    final generation = ++_generation;
    setState(() => _error = null);
    try {
      final people = await ChatRepository(SessionScope.of(context))
          .people(query);
      if (mounted && generation == _generation) {
        setState(
          () => _contacts = people.map((p) => _ChatItem.person(p)).toList(),
        );
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Kontak belum dapat dimuat.');
    }
  }

  Future<void> _submit() async {
    if (_busy || !_formKey.currentState!.validate()) return;
    if (_selected.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pilih minimal satu anggota')),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ChatRepository(SessionScope.of(context))
          .createGroup(_nameController.text.trim(), _selected.toList());
      if (mounted) Navigator.pop(context, _nameController.text.trim());
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) setState(() => _error = 'Grup gagal dibuat.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _searchTimer?.cancel();
    _generation++;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Buat grup baru'),
        backgroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text(
              'Nama grup',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 9),
            TextFormField(
              controller: _nameController,
              maxLength: 60,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Nama grup wajib diisi'
                  : null,
              decoration: InputDecoration(
                hintText: 'Contoh: Tim Kasir Pagi',
                prefixIcon: const Icon(Icons.groups_outlined),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Pilih anggota',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              '${_selected.length} anggota dipilih',
              style: const TextStyle(fontSize: 12, color: AppTheme.muted),
            ),
            const SizedBox(height: 10),
            if (_error != null)
              Text(_error!, style: const TextStyle(color: Colors.red)),
            TextField(
              decoration: const InputDecoration(hintText: 'Cari anggota'),
              onChanged: (value) {
                _searchTimer?.cancel();
                _searchTimer = Timer(
                  const Duration(milliseconds: 350),
                  () => _loadPeople(value),
                );
              },
            ),
            for (final person in _contacts)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  person.name,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                subtitle: Text(
                  person.subtitle,
                  style: const TextStyle(fontSize: 11),
                ),
                value: _selected.contains(person.userId),
                activeColor: AppTheme.orange,
                onChanged: (value) => setState(() {
                  if (value == true) {
                    if (_selected.length < 99) _selected.add(person.userId!);
                  } else {
                    _selected.remove(person.userId);
                  }
                }),
              ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
          child: SizedBox(
            height: 52,
            child: FilledButton(
              onPressed: _busy ? null : _submit,
              style: FilledButton.styleFrom(backgroundColor: AppTheme.orange),
              child: const Text('Buat grup'),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChatItem {
  const _ChatItem(
    this.initials,
    this.name,
    this.subtitle,
    this.time, {
    this.unread = 0,
    this.online = false,
    this.group = false,
    this.department,
    this.position,
    this.id,
    this.userId,
    this.hasAvatar = false,
  });
  final String initials;
  final String name;
  final String subtitle;
  final String time;
  final int unread;
  final bool online;
  final bool group;
  final String? department;
  final String? position;
  final int? id, userId;
  final bool hasAvatar;
  factory _ChatItem.person(Map<String, dynamic> p, {bool online = false}) =>
      _ChatItem(
        initialsOf(p['name'] as String),
        p['name'] as String,
        p['employee_code'] as String,
        '',
        userId: p['id'] as int,
        department: p['department_name'] as String?,
        position: p['job_title'] as String?,
        online: online,
        hasAvatar: p['avatar_url'] != null,
      );

  String get staffInfo => group
      ? ''
      : [
          department?.trim().isNotEmpty == true
              ? department!.trim()
              : 'Divisi belum diisi',
          position?.trim().isNotEmpty == true
              ? position!.trim()
              : 'Jabatan belum diisi',
        ].join(' \u2022 ');
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({required this.item, required this.onTap});
  final _ChatItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: item.staffInfo.isEmpty ? 76 : 86,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  StaffAvatar(
                    userId: item.hasAvatar ? item.userId : null,
                    radius: 24,
                    backgroundColor: item.group
                        ? const Color(0xFFFFE1CF)
                        : const Color(0xFFF1EAE5),
                    child: Text(
                      item.initials,
                      style: const TextStyle(
                        color: Color(0xFFB94410),
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (item.online)
                    const Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 6,
                        backgroundColor: Color(0xFF19A46D),
                        child: CircleAvatar(
                          radius: 4,
                          backgroundColor: Color(0xFF19A46D),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.dark,
                      ),
                    ),
                    if (item.staffInfo.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        item.staffInfo,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFFB94410),
                        ),
                      ),
                    ],
                    const SizedBox(height: 5),
                    Text(
                      item.subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 7),
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    item.time,
                    style: TextStyle(
                      fontSize: 10,
                      color: item.unread > 0
                          ? const Color(0xFFB94410)
                          : AppTheme.muted,
                    ),
                  ),
                  if (item.unread > 0) ...[
                    const SizedBox(height: 7),
                    CircleAvatar(
                      radius: 11,
                      backgroundColor: AppTheme.orange,
                      child: Text(
                        '${item.unread}',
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
        ),
      ),
    );
  }
}

class ChatDetailPage extends StatefulWidget {
  const ChatDetailPage({
    super.key,
    required this.name,
    required this.initials,
    required this.conversationId,
    this.controller,
    this.avatarUserId,
    this.staffInfo,
    this.isGroup = false,
    this.department,
    this.position,
    this.online = false,
  });
  final String name;
  final int conversationId;
  final ConversationController? controller;
  final int? avatarUserId;
  final String initials;
  final String? staffInfo;
  final bool isGroup;
  final String? department;
  final String? position;
  final bool online;

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage>
    with WidgetsBindingObserver {
  final _controller = TextEditingController();
  final _scroll = AutoScrollController(axis: Axis.vertical);
  bool _jumpingPin = false;
  int? _highlightedMessage;
  Timer? _highlightTimer;
  final _viewportKey = GlobalKey();
  final Map<String, GlobalKey> _messageAnchors = {};
  bool _positioned = false,
      _scrollFramePending = false,
      _pendingFollow = false,
      _pendingInstant = false,
      _followNext = false;
  String? _latestIdentity;
  String? _oldestIdentity;
  ({GlobalKey key, double y})? _pendingAnchor;
  bool _olderCheckScheduled = false,
      _historyInteraction = false,
      _animatingToLatest = false;
  ConversationController? _chat;
  List<ChatMessage> get _messages => _chat?.messages ?? [];
  Set<int> get _starredMessages => _chat?.starred ?? {};
  ChatMessage? _replyTo;
  ChatMessage? get _pinnedMessage => _chat?.pinned;
  bool _uploading = false;
  int _readThrough = 0;
  bool _showEmojiPicker = false;
  static const _maxAttachmentBytes = 20 * 1024 * 1024;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _chat?.load();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_chat == null) {
      _chat =
          widget.controller ??
                ConversationController(
                  ChatRepository(SessionScope.of(context)),
                  widget.conversationId,
                  group: widget.isGroup,
                )
            ..addListener(_changed);
      _chat!.start(realtime: widget.controller == null);
    }
  }

  void _changed() {
    if (!mounted) return;
    final bottom = !_scroll.hasClients || _scroll.offset <= 80;
    final latest = _messages.isEmpty ? null : _identity(_messages.last);
    final oldest = _messages.isEmpty ? null : _identity(_messages.first);
    final olderArrived = _oldestIdentity != null && oldest != _oldestIdentity;
    final first = !_positioned && latest != null;
    final changed = latest != _latestIdentity;
    if (first) _positioned = true;
    if (_jumpingPin) {
      _pendingFollow = false;
      _pendingAnchor = null;
    } else if (first || _followNext || (changed && bottom)) {
      _pendingFollow = true;
      _pendingInstant = _pendingInstant || first;
    } else if (changed || olderArrived) {
      _pendingAnchor ??= _captureAnchor();
    }
    _followNext = false;
    _latestIdentity = latest;
    _oldestIdentity = oldest;
    setState(() {});
    if (_scrollFramePending) return;
    _scrollFramePending = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollFramePending = false;
      if (!mounted) return;
      final follow = _pendingFollow,
          instant = _pendingInstant,
          anchor = _pendingAnchor;
      _pendingFollow = false;
      _pendingInstant = false;
      _pendingAnchor = null;
      if (_scroll.hasClients) {
        if (follow) {
          if (instant) {
            _scroll.jumpTo(0);
          } else if (_scroll.offset.abs() > 0.5) {
            _animatingToLatest = true;
            _scroll
                .animateTo(
                  0,
                  duration: const Duration(milliseconds: 240),
                  curve: Curves.easeOutCubic,
                )
                .whenComplete(() {
                  _animatingToLatest = false;
                  if (mounted) _markRead();
                });
          }
        } else if (anchor != null) {
          final box = anchor.key.currentContext?.findRenderObject();
          if (box is RenderBox && box.attached) {
            final delta = anchor.y - box.localToGlobal(Offset.zero).dy;
            final target = (_scroll.offset + delta)
                .clamp(0.0, _scroll.position.maxScrollExtent)
                .toDouble();
            if ((target - _scroll.offset).abs() > 0.5) _scroll.jumpTo(target);
          }
        }
      }
      _markRead();
      if (_historyInteraction) _scheduleOlder();
    });
  }

  String _identity(ChatMessage message) => message.clientId.isEmpty
      ? 'id:${message.id}'
      : 'client:${message.clientId}';
  ({GlobalKey key, double y})? _captureAnchor() {
    final viewport = _viewportKey.currentContext?.findRenderObject();
    if (viewport is! RenderBox) return null;
    final top = viewport.localToGlobal(Offset.zero).dy;
    final bottom = top + viewport.size.height;
    ({GlobalKey key, double y})? result;
    for (final key in _messageAnchors.values) {
      final box = key.currentContext?.findRenderObject();
      if (box is! RenderBox || !box.attached) continue;
      final y = box.localToGlobal(Offset.zero).dy;
      if (y >= top && y < bottom && (result == null || y < result.y)) {
        result = (key: key, y: y);
      }
    }
    return result;
  }

  void _markRead() {
    if (!mounted ||
        !(ModalRoute.of(context)?.isCurrent ?? false) ||
        (WidgetsBinding.instance.lifecycleState != null &&
            WidgetsBinding.instance.lifecycleState !=
                AppLifecycleState.resumed)) {
      return;
    }
    if (!_positioned || (_scroll.hasClients && _scroll.offset > 80)) return;
    final ids = _messages.where((m) => m.id > 0).map((m) => m.id).toList();
    if (ids.isEmpty) return;
    final through = ids.reduce((a, b) => a > b ? a : b);
    if (through <= _readThrough) return;
    _readThrough = through;
    _chat!.repo.read(widget.conversationId, through).catchError((Object _) {
      _readThrough = 0;
    });
  }

  Future<void> _older() async {
    if (_chat == null || _chat!.loading || !_chat!.hasMore) return;
    _pendingAnchor ??= _captureAnchor();
    await _chat!.load(older: true);
  }

  Future<void> _jumpToPinned() async {
    final pinned = _pinnedMessage;
    if (pinned == null || _jumpingPin || _chat == null) return;
    setState(() {
      _jumpingPin = true;
      _historyInteraction = false;
      _pendingFollow = false;
      _pendingAnchor = null;
    });
    try {
      final found = await _chat!.ensureMessageLoaded(pinned.id);
      if (!mounted) return;
      if (!found) {
        _showError('Pesan tersemat tidak ditemukan atau sudah tidak tersedia.');
        return;
      }
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted || !_scroll.hasClients) return;
      final index = _messages.indexWhere((message) => message.id == pinned.id);
      if (index < 0) return;
      await _scroll.scrollToIndex(
        _messages.length - 1 - index,
        preferPosition: AutoScrollPosition.middle,
        duration: const Duration(milliseconds: 260),
      );
      if (!mounted) return;
      final message = _messages.firstWhere(
        (message) => message.id == pinned.id,
      );
      final target = _messageAnchors[_identity(message)]?.currentContext;
      if (target == null || !target.mounted) {
        _showError('Pesan belum dapat ditampilkan. Coba lagi.');
        return;
      }
      await Scrollable.ensureVisible(
        target,
        alignment: 0.5,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
      );
      if (!mounted) return;
      _highlightTimer?.cancel();
      setState(() => _highlightedMessage = pinned.id);
      _highlightTimer = Timer(const Duration(milliseconds: 1600), () {
        if (mounted) setState(() => _highlightedMessage = null);
      });
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Pesan tersemat belum dapat dibuka. Silakan coba lagi.');
    } finally {
      if (mounted) setState(() => _jumpingPin = false);
    }
  }

  void _scheduleOlder() {
    if (_jumpingPin ||
        !mounted ||
        !_positioned ||
        !_scroll.hasClients ||
        _pendingFollow ||
        _animatingToLatest) {
      return;
    }
    // reverse:true puts the oldest loaded message at maxScrollExtent.
    if (_scroll.position.extentAfter > 180 || _scroll.offset <= 80) {
      _historyInteraction = false;
      return;
    }
    if (_chat?.hasMore != true || _chat?.error != null) {
      _historyInteraction = false;
      return;
    }
    _historyInteraction = true;
    if (_olderCheckScheduled || _chat!.loading) return;
    _olderCheckScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _olderCheckScheduled = false;
      if (!mounted ||
          _jumpingPin ||
          !_scroll.hasClients ||
          _scroll.position.extentAfter > 180 ||
          _animatingToLatest) {
        return;
      }
      _older();
    });
    WidgetsBinding.instance.scheduleFrame();
  }

  @override
  void dispose() {
    _highlightTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _scroll.dispose();
    _chat?.removeListener(_changed);
    _chat?.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final message = _controller.text.trim();
    if (message.isEmpty) return;
    if (message.runes.length > 4000) {
      _showError('Pesan maksimal 4000 karakter.');
      return;
    }
    if ((_chat?.userId ?? 0) == 0) {
      _showError('Tunggu percakapan selesai dimuat.');
      return;
    }
    final reply = _replyTo;
    _followNext = true;
    setState(() => _replyTo = null);
    _controller.clear();
    try {
      await _chat!.send(message, reply: reply);
    } on ApiException catch (e) {
      _showError(e.message);
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final photo = await ImagePicker().pickImage(
        source: source,
        imageQuality: 85,
      );
      if (photo == null) return;
      if (await photo.length() > _maxAttachmentBytes) {
        _showError('Foto melebihi batas 20 MB');
        return;
      }
      final bytes = await photo.readAsBytes();
      if (!mounted) return;
      await _upload(bytes, photo.name);
    } catch (_) {
      _showError('Foto tidak dapat dibuka. Periksa izin kamera atau galeri.');
    }
  }

  Future<void> _pickFile() async {
    try {
      final result = await FilePicker.pickFiles(type: FileType.any);
      if (result.isEmpty) return;
      final file = result.single;
      final size = await file.length();
      if (size == null) {
        _showError('Ukuran file tidak dapat diperiksa');
        return;
      }
      if (size > _maxAttachmentBytes) {
        _showError('File melebihi batas 20 MB');
        return;
      }
      if (!mounted) return;
      await _upload(await file.readAsBytes(), file.name);
    } catch (_) {
      _showError('File tidak dapat dibuka. Coba lagi.');
    }
  }

  Future<void> _upload(Uint8List bytes, String name) async {
    if (_uploading) return;
    setState(() => _uploading = true);
    try {
      _followNext = true;
      await _chat!.upload(bytes, name);
    } on ApiException catch (e) {
      _followNext = false;
      _showError(e.message);
    } catch (_) {
      _followNext = false;
      _showError('Lampiran gagal dikirim.');
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  void _showAttachmentMenu() {
    if (_uploading) return;
    FocusScope.of(context).unfocus();
    setState(() => _showEmojiPicker = false);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Kirim lampiran',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppTheme.orange,
                ),
                title: const Text('Foto dari galeri'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_outlined,
                  color: AppTheme.orange,
                ),
                title: const Text('Ambil foto dengan kamera'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickImage(ImageSource.camera);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.attach_file_rounded,
                  color: AppTheme.orange,
                ),
                title: const Text('Pilih file'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _pickFile();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _toggleEmojiPicker() {
    FocusScope.of(context).unfocus();
    setState(() => _showEmojiPicker = !_showEmojiPicker);
  }

  void _insertEmoji(String emoji) {
    final selection = _controller.selection;
    final start = selection.isValid ? selection.start : _controller.text.length;
    final end = selection.isValid ? selection.end : _controller.text.length;
    final text = _controller.text.replaceRange(start, end, emoji);
    _controller.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: start + emoji.length),
    );
  }

  Future<void> _openConversationInfo() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConversationInfoPage(
          conversationId: widget.conversationId,
          avatarUserId: widget.avatarUserId,
          name: widget.name,
          initials: widget.initials,
          isGroup: widget.isGroup,
          department: widget.department,
          position: widget.position,
          online: widget.online,
        ),
      ),
    );
    if (mounted) _markRead();
  }

  Future<void> _handleMessageAction(
    _MessageAction action,
    ChatMessage message,
  ) async {
    try {
      switch (action) {
        case _MessageAction.reply:
          setState(() => _replyTo = message);
        case _MessageAction.forward:
          final people = await _chat!.repo.people();
          if (!mounted) return;
          final destination = await showModalBottomSheet<int>(
            context: context,
            showDragHandle: true,
            builder: (sheetContext) => SafeArea(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const ListTile(
                      title: Text(
                        'Teruskan pesan ke',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    for (final person in people)
                      ListTile(
                        leading: const Icon(
                          Icons.chat_bubble_outline_rounded,
                          color: AppTheme.orange,
                        ),
                        title: Text(person['name'] as String),
                        onTap: () =>
                            Navigator.pop(sheetContext, person['id'] as int),
                      ),
                  ],
                ),
              ),
            ),
          );
          if (destination != null && mounted) {
            await _chat!.repo.forward(
              widget.conversationId,
              message.id,
              destination,
            );
            _showError('Pesan diteruskan.');
          }
        case _MessageAction.star:
          await _chat!.flag(
            message,
            'star',
            !_starredMessages.contains(message.id),
          );
        case _MessageAction.pin:
          await _chat!.flag(message, 'pin', _pinnedMessage?.id != message.id);
        case _MessageAction.edit:
          final input = TextEditingController(text: message.text);
          final value = await showDialog<String>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Edit pesan'),
              content: TextField(controller: input, maxLength: 4000),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Batal'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, input.text),
                  child: const Text('Simpan'),
                ),
              ],
            ),
          );
          if (value != null) {
            await _chat!.edit(message, value);
          }
        case _MessageAction.copy:
          await Clipboard.setData(ClipboardData(text: message.text));
          _showError('Pesan disalin');
      }
    } on ApiException catch (e) {
      _showError(e.message);
    } catch (_) {
      _showError('Tindakan pesan gagal. Silakan coba lagi.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF9F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        titleSpacing: 0,
        toolbarHeight: widget.isGroup ? 56 : 72,
        title: InkWell(
          onTap: _openConversationInfo,
          borderRadius: BorderRadius.circular(12),
          child: Row(
            children: [
              StaffAvatar(
                userId: widget.avatarUserId,
                radius: 17,
                backgroundColor: const Color(0xFFFFE1CF),
                child: Text(
                  widget.initials,
                  style: const TextStyle(
                    color: Color(0xFFB94410),
                    fontSize: 11,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (!widget.isGroup)
                      Padding(
                        padding: const EdgeInsets.only(top: 3),
                        child: Text(
                          '${widget.department?.trim().isNotEmpty == true ? widget.department!.trim() : 'Departemen belum diisi'} \u2022 ${widget.position?.trim().isNotEmpty == true ? widget.position!.trim() : 'Jabatan belum diisi'}',
                          key: const ValueKey('chat-header-staff-info'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppTheme.muted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: Column(
        children: [
          if (_uploading) const LinearProgressIndicator(),
          if (_pinnedMessage != null)
            Container(
              color: const Color(0xFFFFE8D9),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: InkWell(
                key: const ValueKey('pinned-message-banner'),
                onTap: _jumpingPin ? null : _jumpToPinned,
                child: Row(
                  children: [
                    _jumpingPin
                        ? const SizedBox(
                            width: 17,
                            height: 17,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(
                            Icons.push_pin_rounded,
                            color: Color(0xFFB94410),
                            size: 17,
                          ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _pinnedMessage!.text,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Lepas sematan',
                      onPressed: () => _handleMessageAction(
                        _MessageAction.pin,
                        _pinnedMessage!,
                      ),
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(
            child: SizedBox.expand(
              key: _viewportKey,
              child: NotificationListener<ScrollNotification>(
                onNotification: (notification) {
                  _markRead();
                  if (notification.depth == 0 &&
                      (notification is ScrollUpdateNotification ||
                          notification is OverscrollNotification ||
                          notification is ScrollEndNotification)) {
                    _scheduleOlder();
                  }
                  return false;
                },
                child: ListView.builder(
                  controller: _scroll,
                  reverse: true,
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.all(16),
                  itemCount: _messages.length + 1,
                  findChildIndexCallback: (key) {
                    if (key is! ValueKey<String>) return null;
                    if (key.value == 'history-controls') {
                      return _messages.length;
                    }
                    final index = _messages.indexWhere(
                      (m) => _identity(m) == key.value,
                    );
                    return index < 0 ? null : _messages.length - 1 - index;
                  },
                  itemBuilder: (context, index) {
                    if (index == _messages.length) {
                      return Column(
                        key: const ValueKey('history-controls'),
                        children: [
                          if (_chat?.loading == true)
                            const LinearProgressIndicator(),
                          if (_chat?.error != null)
                            Column(
                              children: [
                                Text(_chat!.error!),
                                TextButton(
                                  onPressed: () => _chat!.failedOlder
                                      ? _older()
                                      : _chat!.load(),
                                  child: const Text('Coba lagi'),
                                ),
                              ],
                            ),
                          if (_chat?.hasMore == true)
                            TextButton(
                              onPressed: _chat!.loading ? null : _older,
                              child: const Text('Pesan lebih lama'),
                            ),
                          const SizedBox(height: 20),
                        ],
                      );
                    }
                    final message = _messages[_messages.length - 1 - index];
                    final identity = _identity(message);
                    return AutoScrollTag(
                      key: ValueKey(identity),
                      controller: _scroll,
                      index: index,
                      child: RepaintBoundary(
                        child: SizedBox(
                          key: _messageAnchors.putIfAbsent(
                            identity,
                            GlobalKey.new,
                          ),
                          child: AnimatedContainer(
                            key: ValueKey('message-highlight-${message.id}'),
                            duration: const Duration(milliseconds: 180),
                            decoration: BoxDecoration(
                              color: _highlightedMessage == message.id
                                  ? const Color(0x33FFB300)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: message.senderId == _chat?.userId
                                ? _localBubble(message)
                                : _bubble(message, false),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (_replyTo != null)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.fromLTRB(11, 7, 5, 7),
                      margin: const EdgeInsets.only(bottom: 7),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE8D9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.reply_rounded,
                            size: 18,
                            color: Color(0xFFB94410),
                          ),
                          const SizedBox(width: 7),
                          Expanded(
                            child: Text(
                              'Membalas: ${_replyTo!.text}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ),
                          IconButton(
                            tooltip: 'Batal balas',
                            onPressed: () => setState(() => _replyTo = null),
                            icon: const Icon(Icons.close_rounded, size: 17),
                          ),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      IconButton(
                        tooltip: 'Tambah lampiran',
                        onPressed: _showAttachmentMenu,
                        icon: const Icon(
                          Icons.add_circle_outline_rounded,
                          color: AppTheme.orange,
                          size: 27,
                        ),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _controller,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _send(),
                          onTap: () {
                            if (_showEmojiPicker) {
                              setState(() => _showEmojiPicker = false);
                            }
                          },
                          decoration: InputDecoration(
                            hintText: 'Tulis pesan...',
                            prefixIcon: IconButton(
                              tooltip: 'Pilih emoji',
                              onPressed: _toggleEmojiPicker,
                              icon: const Icon(
                                Icons.emoji_emotions_outlined,
                                color: Color(0xFF9B877C),
                              ),
                            ),
                            filled: true,
                            fillColor: const Color(0xFFF8F5F2),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(24),
                              borderSide: BorderSide.none,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                        onPressed: (_chat?.userId ?? 0) == 0 ? null : _send,
                        style: IconButton.styleFrom(
                          backgroundColor: AppTheme.orange,
                        ),
                        icon: const Icon(Icons.send_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_showEmojiPicker)
            SizedBox(
              height: 190,
              child: GridView.count(
                padding: const EdgeInsets.all(10),
                crossAxisCount: 8,
                children: [
                  for (final emoji in const [
                    '\u{1F600}',
                    '\u{1F604}',
                    '\u{1F602}',
                    '\u{1F60A}',
                    '\u{1F60D}',
                    '\u{1F970}',
                    '\u{1F60E}',
                    '\u{1F914}',
                    '\u{1F622}',
                    '\u{1F62D}',
                    '\u{1F62E}',
                    '\u{1F605}',
                    '\u{1F607}',
                    '\u{1F609}',
                    '\u{1F60B}',
                    '\u{1F64C}',
                    '\u{1F44D}',
                    '\u{1F44F}',
                    '\u{1F64F}',
                    '\u{1F4AA}',
                    '\u{1F44B}',
                    '\u{2764}',
                    '\u{1F525}',
                    '\u{2728}',
                  ])
                    InkWell(
                      onTap: () => _insertEmoji(emoji),
                      child: Center(
                        child: Text(
                          emoji,
                          style: const TextStyle(fontSize: 25),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _bubble(ChatMessage message, bool mine) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: BoxConstraints(
            maxWidth: (MediaQuery.sizeOf(context).width - 90)
                .clamp(120, 260)
                .toDouble(),
          ),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: mine ? AppTheme.orange : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.isGroup)
                Text(
                  message.senderName,
                  style: const TextStyle(fontSize: 10, color: AppTheme.muted),
                ),
              if (message.attachmentId != null)
                _ChatAttachment(message: message, repo: _chat!.repo),
              if (message.replyTo?.isNotEmpty == true)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    message.replyTo!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 10, color: AppTheme.muted),
                  ),
                ),
              _compactBody(message, mine),
            ],
          ),
        ),
        _messageMenu(message),
      ],
    ),
  );

  Widget _localBubble(ChatMessage message) => Align(
    alignment: Alignment.centerRight,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _messageMenu(message),
        Container(
          constraints: BoxConstraints(
            maxWidth: (MediaQuery.sizeOf(context).width - 90)
                .clamp(120, 260)
                .toDouble(),
          ),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppTheme.orange,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (message.replyTo != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 7),
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: const Color(0x33FFFFFF),
                    borderRadius: BorderRadius.circular(7),
                  ),
                  child: Text(
                    message.replyTo!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 11, color: Colors.white),
                  ),
                ),
              if (message.imageBytes != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.memory(
                    message.imageBytes!,
                    width: 220,
                    height: 180,
                    fit: BoxFit.cover,
                  ),
                ),
              if (message.isFile)
                const Padding(
                  padding: EdgeInsets.only(bottom: 5),
                  child: Icon(
                    Icons.insert_drive_file_outlined,
                    color: Colors.white,
                  ),
                ),
              if (message.attachmentId != null)
                _ChatAttachment(message: message, repo: _chat!.repo),
              _compactBody(message, true),
              if (message.failed)
                TextButton(
                  onPressed: () => _chat!.retry(message),
                  child: const Text(
                    'Kirim ulang',
                    style: TextStyle(color: Colors.white),
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _compactBody(ChatMessage message, bool mine) => Builder(
    builder: (context) {
      final time =
          '${message.createdAt.hour.toString().padLeft(2, '0')}:${message.createdAt.minute.toString().padLeft(2, '0')}';
      final timeStyle = DefaultTextStyle.of(context).style.merge(
        TextStyle(
          fontSize: 9,
          color: mine ? const Color(0xFFFFEEE3) : AppTheme.muted,
        ),
      );
      final painter = TextPainter(
        text: TextSpan(text: time, style: timeStyle),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      final starred = _starredMessages.contains(message.id);
      final width =
          painter.width.ceilToDouble() +
          2 +
          (mine ? 17 : 0) +
          (starred ? 14 : 0);
      final height = painter.height < 13 ? 13.0 : painter.height;
      painter.dispose();
      final read =
          mine &&
          !widget.isGroup &&
          message.id > 0 &&
          !message.pending &&
          !message.failed &&
          message.id <= (_chat?.peerRead ?? 0);
      final label = message.failed
          ? 'Gagal dikirim'
          : message.pending
          ? 'Sedang mengirim'
          : read
          ? 'Sudah dibaca'
          : 'Tersimpan di server';
      return CompactMessageText(
        key: ValueKey('message-body-${message.id}'),
        text: message.text,
        style: TextStyle(
          fontSize: !message.isFile && _isEmojiOnly(message.text) ? 34 : 13,
          color: mine ? Colors.white : AppTheme.dark,
        ),
        trailingWidth: width,
        trailingHeight: height,
        trailing: Row(
          key: ValueKey('message-meta-${message.id}'),
          mainAxisSize: MainAxisSize.min,
          children: [
            if (starred) ...[
              Icon(
                Icons.star_rounded,
                size: 11,
                color: mine ? Colors.white : AppTheme.orange,
              ),
              const SizedBox(width: 3),
            ],
            Text(
              time,
              key: ValueKey('message-time-${message.id}'),
              style: timeStyle,
              textDirection: TextDirection.ltr,
            ),
            if (mine) ...[
              const SizedBox(width: 4),
              Tooltip(
                message: label,
                child: Icon(
                  message.failed
                      ? Icons.error_outline
                      : message.pending
                      ? Icons.schedule
                      : read
                      ? Icons.done_all
                      : Icons.check,
                  key: ValueKey('message-status-${message.id}'),
                  size: 13,
                  color: read
                      ? const Color(0xFF0755C9)
                      : const Color(0xFFFFEEE3),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );

  Widget _messageMenu(ChatMessage message) => message.id <= 0
      ? const SizedBox(width: 32)
      : PopupMenuButton<_MessageAction>(
          tooltip: 'Aksi pesan',
          padding: EdgeInsets.zero,
          icon: Icon(
            Icons.more_vert_rounded,
            size: 19,
            color: const Color(0xFF9C7865),
          ),
          onSelected: (action) => _handleMessageAction(action, message),
          itemBuilder: (_) => [
            if (message.senderId == _chat?.userId &&
                !message.isFile &&
                DateTime.now().difference(message.createdAt) <
                    const Duration(minutes: 2))
              const PopupMenuItem(
                value: _MessageAction.edit,
                child: _ActionLabel(Icons.edit_outlined, 'Edit pesan'),
              ),
            const PopupMenuItem(
              value: _MessageAction.reply,
              child: _ActionLabel(Icons.reply_rounded, 'Balas'),
            ),
            if (message.imageBytes == null && !message.isFile)
              const PopupMenuItem(
                value: _MessageAction.forward,
                child: _ActionLabel(Icons.forward_rounded, 'Teruskan'),
              ),
            PopupMenuItem(
              value: _MessageAction.star,
              child: _ActionLabel(
                _starredMessages.contains(message.id)
                    ? Icons.star_rounded
                    : Icons.star_border_rounded,
                _starredMessages.contains(message.id)
                    ? 'Hapus bintang'
                    : 'Beri bintang',
              ),
            ),
            PopupMenuItem(
              value: _MessageAction.pin,
              child: _ActionLabel(
                Icons.push_pin_outlined,
                _pinnedMessage?.id == message.id ? 'Lepas sematan' : 'Sematkan',
              ),
            ),
            if (message.imageBytes == null && !message.isFile)
              const PopupMenuItem(
                value: _MessageAction.copy,
                child: _ActionLabel(Icons.copy_rounded, 'Salin'),
              ),
          ],
        );

  bool _isEmojiOnly(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    var hasEmoji = false;
    for (final rune in trimmed.runes) {
      if (rune == 0x20 ||
          rune == 0x200D ||
          rune == 0xFE0F ||
          rune == 0xFE0E ||
          rune == 0x20E3) {
        continue;
      }
      if ((rune >= 0x1F000 && rune <= 0x1FAFF) ||
          (rune >= 0x2300 && rune <= 0x23FF) ||
          (rune >= 0x2600 && rune <= 0x27BF) ||
          rune == 0x00A9 ||
          rune == 0x00AE ||
          rune == 0x203C ||
          rune == 0x2049 ||
          rune == 0x2122 ||
          rune == 0x2139) {
        hasEmoji = true;
        continue;
      }
      return false;
    }
    return hasEmoji;
  }
}

class _ChatAttachment extends StatefulWidget {
  const _ChatAttachment({required this.message, required this.repo});
  final ChatMessage message;
  final ChatRepository repo;
  @override
  State<_ChatAttachment> createState() => _ChatAttachmentState();
}

class _ChatAttachmentState extends State<_ChatAttachment> {
  Future<Uint8List>? _image;
  bool _busy = false;
  @override
  void initState() {
    super.initState();
    if (widget.message.mime?.startsWith('image/') == true) {
      _image = widget.repo.attachment(widget.message.attachmentId!);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_image != null) {
      return FutureBuilder<Uint8List>(
        future: _image,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const SizedBox(
              width: 220,
              height: 180,
              child: Center(child: Text('Foto tidak dapat dimuat.')),
            );
          }
          if (!snapshot.hasData) {
            return const SizedBox(
              width: 220,
              height: 180,
              child: Center(child: CircularProgressIndicator()),
            );
          }
          return InkWell(
            onTap: () => showDialog<void>(
              context: context,
              builder: (ctx) => Dialog(
                child: InteractiveViewer(
                  child: Image.memory(
                    snapshot.data!,
                    errorBuilder: (_, _, _) => const Text('Foto tidak valid.'),
                  ),
                ),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                snapshot.data!,
                width: 220,
                height: 180,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Text('Foto tidak valid.'),
              ),
            ),
          );
        },
      );
    }
    return TextButton.icon(
      onPressed: _busy
          ? null
          : () async {
              setState(() => _busy = true);
              try {
                final bytes = await widget.repo.attachment(
                  widget.message.attachmentId!,
                );
                await FilePicker.saveFile(
                  fileName: (widget.message.fileName ?? 'lampiran').replaceAll(
                    RegExp(r'[/\\\x00-\x1f]'),
                    '_',
                  ),
                  bytes: bytes,
                  mimeType: widget.message.mime ?? 'application/octet-stream',
                );
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Lampiran gagal diunduh.')),
                  );
                }
              } finally {
                if (mounted) setState(() => _busy = false);
              }
            },
      icon: const Icon(Icons.download_rounded),
      label: Text(widget.message.fileName ?? 'Unduh lampiran', maxLines: 2),
    );
  }
}

enum _MessageAction { reply, forward, star, pin, copy, edit }

class _ActionLabel extends StatelessWidget {
  const _ActionLabel(this.icon, this.label);
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 19, color: const Color(0xFFB94410)),
      const SizedBox(width: 12),
      Text(label),
    ],
  );
}
