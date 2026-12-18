import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme.dart';
import 'conversation_info_page.dart';

class ChatPage extends StatefulWidget {
  const ChatPage({super.key, this.initialTab = 0});

  final int initialTab;

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  late int _tab = widget.initialTab;
  String _query = '';
  final _searchController = TextEditingController();
  final List<_ChatItem> _createdGroups = [];

  Future<void> _createGroup() async {
    final name = await Navigator.of(
      context,
    ).push<String>(MaterialPageRoute(builder: (_) => const CreateGroupPage()));
    if (!mounted || name == null) return;
    setState(() {
      _createdGroups.insert(
        0,
        _ChatItem('GR', name, 'Grup baru', 'Baru', group: true),
      );
      _tab = 1;
      _query = '';
      _searchController.clear();
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = switch (_tab) {
      0 => _conversations,
      1 => [..._createdGroups, ..._groups],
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
                    : () => setState(() => _tab = 2),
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
            onChanged: (value) => setState(() => _query = value),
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
                    onTap: () => setState(() {
                      _tab = index;
                      _query = '';
                      _searchController.clear();
                    }),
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
          child: filtered.isEmpty
              ? const Center(
                  child: Text(
                    'Tidak ada hasil yang ditemukan',
                    style: TextStyle(color: AppTheme.muted),
                  ),
                )
              : ListView.separated(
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
                    return _ChatRow(
                      item: item,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ChatDetailPage(
                            name: item.name,
                            initials: item.initials,
                            staffInfo: item.group ? null : item.staffInfo,
                            isGroup: item.group,
                            department: item.department,
                            position: item.position,
                            online: item.online,
                          ),
                        ),
                      ),
                    );
                  },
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
  final Set<String> _selected = {};

  @override
  void dispose() {
    _nameController.dispose();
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
                value: _selected.contains(person.name),
                activeColor: AppTheme.orange,
                onChanged: (value) => setState(() {
                  if (value == true) {
                    _selected.add(person.name);
                  } else {
                    _selected.remove(person.name);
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
              onPressed: () {
                if (!_formKey.currentState!.validate()) return;
                if (_selected.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Pilih minimal satu anggota')),
                  );
                  return;
                }
                Navigator.of(context).pop(_nameController.text.trim());
              },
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

  String get staffInfo =>
      department == null || position == null ? '' : '$department • $position';
}

const _conversations = [
  _ChatItem(
    'TG',
    'Tim Kasir Outlet Gejayan',
    'Dewi: Nota retur pagi sudah diverifikasi',
    '09:42',
    unread: 3,
    group: true,
  ),
  _ChatItem(
    'BS',
    'Budi Santoso',
    'Tolong cek rak promo depan kasir ya',
    '09:38',
    unread: 1,
    online: true,
    department: 'Operasional',
    position: 'Staff Kasir',
  ),
  _ChatItem(
    'KS',
    'Koordinasi Stok Sudirman',
    'Anda: Baik, stok susu UHT sudah masuk',
    'Kemarin',
    group: true,
  ),
  _ChatItem(
    'DN',
    'Dewi Nuraini',
    'Terima kasih, Rina!',
    'Kemarin',
    online: true,
    department: 'Operasional',
    position: 'Staff Kasir',
  ),
  _ChatItem(
    'AP',
    'Andi Pratama',
    'Foto sudah saya kirim',
    'Senin',
    department: 'Gudang',
    position: 'Staff Gudang',
  ),
];

const _groups = [
  _ChatItem(
    'TG',
    'Tim Kasir Outlet Gejayan',
    '12 anggota • 3 pesan belum dibaca',
    '09:42',
    unread: 3,
    group: true,
  ),
  _ChatItem(
    'KS',
    'Koordinasi Stok Sudirman',
    '8 anggota',
    'Kemarin',
    group: true,
  ),
  _ChatItem('OP', 'Operasional Pagi', '24 anggota', 'Senin', group: true),
];

const _contacts = [
  _ChatItem(
    'DN',
    'Dewi Nuraini',
    'STF-0024',
    '',
    online: true,
    department: 'Operasional',
    position: 'Staff Kasir',
  ),
  _ChatItem(
    'AP',
    'Andi Pratama',
    'STF-0019',
    '',
    department: 'Gudang',
    position: 'Staff Gudang',
  ),
  _ChatItem(
    'SL',
    'Siti Lestari',
    'STF-0041',
    '',
    online: true,
    department: 'Operasional',
    position: 'Supervisor',
  ),
  _ChatItem(
    'FR',
    'Fajar Ramadhan',
    'STF-0037',
    '',
    department: 'Operasional',
    position: 'Staff',
  ),
];

class _ChatRow extends StatelessWidget {
  const _ChatRow({required this.item, required this.onTap});
  final _ChatItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: item.staffInfo.isEmpty ? 76 : 86,
        child: Row(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                CircleAvatar(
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
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: Color(0xFFB94410),
                      ),
                    ),
                  ],
                  const SizedBox(height: 5),
                  Text(
                    item.subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: AppTheme.muted),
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
    );
  }
}

class ChatDetailPage extends StatefulWidget {
  const ChatDetailPage({
    super.key,
    required this.name,
    required this.initials,
    this.staffInfo,
    this.isGroup = false,
    this.department,
    this.position,
    this.online = false,
  });
  final String name;
  final String initials;
  final String? staffInfo;
  final bool isGroup;
  final String? department;
  final String? position;
  final bool online;

  @override
  State<ChatDetailPage> createState() => _ChatDetailPageState();
}

class _ChatDetailPageState extends State<ChatDetailPage> {
  final _controller = TextEditingController();
  final List<_LocalMessage> _messages = [];
  final Set<int> _starredMessages = {};
  _LocalMessage? _replyTo;
  _LocalMessage? _pinnedMessage;
  int _nextMessageId = 1;
  bool _showEmojiPicker = false;
  static const _maxAttachmentBytes = 20 * 1024 * 1024;
  static const _incomingMessage = _LocalMessage(
    id: 0,
    text: 'Halo, ada yang bisa dibantu?',
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _send() {
    final message = _controller.text.trim();
    if (message.isEmpty) return;
    setState(() {
      _messages.add(
        _LocalMessage(
          id: _nextMessageId++,
          text: message,
          replyTo: _replyTo?.text,
        ),
      );
      _replyTo = null;
    });
    _controller.clear();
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
      setState(
        () => _messages.add(
          _LocalMessage(
            id: _nextMessageId++,
            text: source == ImageSource.camera ? 'Foto dari kamera' : 'Foto',
            imageBytes: bytes,
          ),
        ),
      );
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
      setState(
        () => _messages.add(
          _LocalMessage(id: _nextMessageId++, text: file.name, isFile: true),
        ),
      );
    } catch (_) {
      _showError('File tidak dapat dibuka. Coba lagi.');
    }
  }

  void _showAttachmentMenu() {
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

  void _openConversationInfo() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ConversationInfoPage(
          name: widget.name,
          initials: widget.initials,
          isGroup: widget.isGroup,
          department: widget.department,
          position: widget.position,
          online: widget.online,
        ),
      ),
    );
  }

  Future<void> _handleMessageAction(
    _MessageAction action,
    _LocalMessage message,
  ) async {
    switch (action) {
      case _MessageAction.reply:
        setState(() => _replyTo = message);
      case _MessageAction.forward:
        final destination = await showModalBottomSheet<String>(
          context: context,
          showDragHandle: true,
          builder: (sheetContext) => SafeArea(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ListTile(
                  title: Text(
                    'Teruskan pesan ke',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                for (final name in const [
                  'Budi Santoso',
                  'Dewi Nuraini',
                  'Tim Kasir Outlet Gejayan',
                ])
                  ListTile(
                    leading: const Icon(
                      Icons.chat_bubble_outline_rounded,
                      color: AppTheme.orange,
                    ),
                    title: Text(name),
                    onTap: () => Navigator.pop(sheetContext, name),
                  ),
              ],
            ),
          ),
        );
        if (destination != null && mounted) {
          _showError('Pratinjau teruskan ke $destination (belum dikirim)');
        }
      case _MessageAction.star:
        setState(() {
          if (!_starredMessages.add(message.id)) {
            _starredMessages.remove(message.id);
          }
        });
      case _MessageAction.pin:
        setState(
          () => _pinnedMessage = _pinnedMessage?.id == message.id
              ? null
              : message,
        );
      case _MessageAction.copy:
        await Clipboard.setData(ClipboardData(text: message.text));
        _showError('Pesan disalin');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFFF9F4),
      appBar: AppBar(
        backgroundColor: Colors.white,
        titleSpacing: 0,
        title: InkWell(
          onTap: _openConversationInfo,
          borderRadius: BorderRadius.circular(12),
          child: Row(
            children: [
              CircleAvatar(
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
                    if (widget.staffInfo != null &&
                        widget.staffInfo!.isNotEmpty)
                      Text(
                        widget.staffInfo!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 10,
                          color: AppTheme.muted,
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
          if (_pinnedMessage != null)
            Container(
              color: const Color(0xFFFFE8D9),
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  const Icon(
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
                    onPressed: () => setState(() => _pinnedMessage = null),
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Center(
                  child: Text(
                    'Hari ini',
                    style: TextStyle(fontSize: 11, color: AppTheme.muted),
                  ),
                ),
                const SizedBox(height: 20),
                _bubble(_incomingMessage, false),
                for (final message in _messages) _localBubble(message),
              ],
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
                            suffixIcon: IconButton(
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
                        onPressed: _send,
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
                    '😀',
                    '😄',
                    '😂',
                    '😊',
                    '😍',
                    '🥰',
                    '😎',
                    '🤔',
                    '😢',
                    '😭',
                    '😮',
                    '😅',
                    '😇',
                    '😉',
                    '😋',
                    '🙌',
                    '👍',
                    '👏',
                    '🙏',
                    '💪',
                    '👋',
                    '❤️',
                    '🔥',
                    '✨',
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

  Widget _bubble(_LocalMessage message, bool mine) => Align(
    alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          constraints: const BoxConstraints(maxWidth: 260),
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: mine ? AppTheme.orange : Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                message.text,
                style: TextStyle(
                  fontSize: 13,
                  color: mine ? Colors.white : AppTheme.dark,
                ),
              ),
              if (_starredMessages.contains(message.id))
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Icon(
                    Icons.star_rounded,
                    size: 15,
                    color: AppTheme.orange,
                  ),
                ),
            ],
          ),
        ),
        _messageMenu(message),
      ],
    ),
  );

  Widget _localBubble(_LocalMessage message) => Align(
    alignment: Alignment.centerRight,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _messageMenu(message),
        Container(
          constraints: const BoxConstraints(maxWidth: 260),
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
              Text(
                message.text,
                style: TextStyle(
                  fontSize:
                      message.imageBytes == null &&
                          !message.isFile &&
                          _isEmojiOnly(message.text)
                      ? 34
                      : 13,
                  color: Colors.white,
                ),
              ),
              if (_starredMessages.contains(message.id))
                const Padding(
                  padding: EdgeInsets.only(top: 4),
                  child: Icon(
                    Icons.star_rounded,
                    size: 15,
                    color: Colors.white,
                  ),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _messageMenu(_LocalMessage message) => PopupMenuButton<_MessageAction>(
    tooltip: 'Aksi pesan',
    padding: EdgeInsets.zero,
    icon: Icon(
      Icons.more_vert_rounded,
      size: 19,
      color: const Color(0xFF9C7865),
    ),
    onSelected: (action) => _handleMessageAction(action, message),
    itemBuilder: (_) => [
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

class _LocalMessage {
  const _LocalMessage({
    required this.id,
    required this.text,
    this.imageBytes,
    this.isFile = false,
    this.replyTo,
  });
  final int id;
  final String text;
  final Uint8List? imageBytes;
  final bool isFile;
  final String? replyTo;
}

enum _MessageAction { reply, forward, star, pin, copy }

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
