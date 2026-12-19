import 'package:material_ui/material_ui.dart';

import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';

import '../../../app/theme.dart';
import '../../../app/session_scope.dart';
import '../../../core/network/api_client.dart';
import '../data/profile_repository.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  ProfileData? _data;
  Uint8List? _avatar;
  bool _started = false, _loading = false, _uploading = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _load();
    }
  }

  Future<void> _load() async {
    if (_loading) return;
    final repo = ProfileRepository(SessionScope.of(context));
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await repo.load();
      if (!mounted) return;
      setState(() {
        _data = data;
        if (!data.profile.hasAvatar) _avatar = null;
      });
      if (data.profile.hasAvatar) {
        final avatar = await repo.avatar();
        if (mounted) setState(() => _avatar = avatar);
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Profil belum dapat dimuat. Silakan coba lagi.',
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _editPhoto() async {
    if (_uploading || _data == null) return;
    final repo = ProfileRepository(SessionScope.of(context));
    setState(() => _uploading = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 1200,
        maxHeight: 1200,
        imageQuality: 85,
      );
      if (file == null || !mounted) return;
      if (await file.length() > 5 * 1024 * 1024) {
        throw const ApiException('Foto maksimal 5 MB.');
      }
      final bytes = await file.readAsBytes();
      final extension = file.name.split('.').last.toLowerCase();
      await repo.upload(bytes, extension);
      final avatar = await repo.avatar();
      if (mounted) {
        setState(() => _avatar = avatar);
        _showInfo(context, 'Foto profil diperbarui.');
      }
    } on ApiException catch (e) {
      if (mounted) _showInfo(context, e.message);
    } catch (_) {
      if (mounted) {
        _showInfo(context, 'Foto gagal diperbarui. Silakan coba lagi.');
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 30),
        children: [
          const Text(
            'Profil',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              color: AppTheme.dark,
            ),
          ),
          const SizedBox(height: 3),
          const Text(
            'Informasi akun dan perangkat Anda',
            style: TextStyle(fontSize: 12, color: AppTheme.muted),
          ),
          const SizedBox(height: 22),
          if (_loading) const LinearProgressIndicator(),
          if (_error != null)
            Column(
              children: [
                Text(_error!, style: const TextStyle(color: Colors.red)),
                TextButton(onPressed: _load, child: const Text('Coba lagi')),
              ],
            ),
          _ProfileHeader(
            profile: _data?.profile,
            avatar: _avatar,
            uploading: _uploading,
            onEditPhoto: _editPhoto,
          ),
          const SizedBox(height: 25),
          const _SectionTitle('Informasi pribadi'),
          const SizedBox(height: 11),
          _InfoCard(
            children: [
              _InfoRow(
                icon: Icons.badge_outlined,
                label: 'Kode pegawai',
                value: _data?.profile.code ?? '-',
              ),
              _InfoRow(
                icon: Icons.apartment_outlined,
                label: 'Departemen',
                value: _data?.profile.department.isNotEmpty == true
                    ? _data!.profile.department
                    : '-',
              ),
              _InfoRow(
                icon: Icons.work_outline_rounded,
                label: 'Jabatan',
                value: _data?.profile.jobTitle.isNotEmpty == true
                    ? _data!.profile.jobTitle
                    : '-',
              ),
              _InfoRow(
                icon: Icons.mail_outline_rounded,
                label: 'Email',
                value: _data?.profile.email.isNotEmpty == true
                    ? _data!.profile.email
                    : '-',
                last: true,
              ),
            ],
          ),
          const SizedBox(height: 25),
          const _SectionTitle('Outlet penugasan'),
          const SizedBox(height: 11),
          _InfoCard(
            children: [
              if (_data?.outlets.isEmpty != false)
                const _InfoRow(
                  icon: Icons.storefront_outlined,
                  label: 'Outlet',
                  value: 'Belum ditugaskan',
                  last: true,
                ),
              for (var i = 0; i < (_data?.outlets.length ?? 0); i++)
                _InfoRow(
                  icon: Icons.storefront_outlined,
                  label: _data!.outlets[i],
                  value: 'Aktif',
                  last: i == _data!.outlets.length - 1,
                ),
            ],
          ),
          const SizedBox(height: 25),
          const _SectionTitle('Perangkat aktif'),
          const SizedBox(height: 11),
          for (final device in _data?.devices ?? <ProfileDevice>[])
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: Colors.white,
                  border: Border.all(color: const Color(0xFFF0E2D9)),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE8D9),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.smartphone_outlined,
                        color: Color(0xFFB94410),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            device.current ? 'Perangkat ini' : device.name,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.dark,
                            ),
                          ),
                          SizedBox(height: 3),
                          Text(
                            device.current ? 'Sesi aktif saat ini' : device.ip,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F8EF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Aktif',
                        style: TextStyle(
                          fontSize: 10,
                          color: Color(0xFF167B4F),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 23),
          OutlinedButton.icon(
            onPressed: () => _showLogoutDialog(context),
            icon: const Icon(Icons.logout_rounded, size: 19),
            label: const Text('Keluar dari akun'),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFB94410),
              side: const BorderSide(color: Color(0xFFF2C9B3)),
              minimumSize: const Size.fromHeight(50),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showInfo(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showLogoutDialog(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari akun?'),
        content: const Text('Anda akan kembali ke halaman login.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      try {
        await SessionScope.of(context).logout();
      } on ApiException catch (e) {
        if (context.mounted) _showInfo(context, e.message);
      } catch (_) {
        if (context.mounted) {
          _showInfo(context, 'Logout gagal. Silakan coba lagi.');
        }
      }
    }
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.onEditPhoto,
    this.profile,
    this.avatar,
    this.uploading = false,
  });
  final VoidCallback onEditPhoto;
  final StaffProfile? profile;
  final Uint8List? avatar;
  final bool uploading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFF8D45), AppTheme.orange],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(21),
        boxShadow: [
          BoxShadow(
            color: AppTheme.orange.withValues(alpha: 0.2),
            blurRadius: 16,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              CircleAvatar(
                radius: 34,
                backgroundColor: Colors.white,
                backgroundImage: avatar == null ? null : MemoryImage(avatar!),
                onBackgroundImageError: avatar == null ? null : (_, _) {},
                child: avatar != null
                    ? null
                    : Text(
                        profile?.initials ?? '',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFFB94410),
                        ),
                      ),
              ),
              Positioned(
                right: -3,
                bottom: -3,
                child: InkWell(
                  onTap: uploading ? null : onEditPhoto,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      color: const Color(0xFFB94410),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: uploading
                        ? const Padding(
                            padding: EdgeInsets.all(4),
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Icon(
                            Icons.camera_alt_outlined,
                            color: Colors.white,
                            size: 14,
                          ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  profile?.name ?? '-',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  profile?.jobTitle ?? '',
                  style: TextStyle(fontSize: 12, color: Colors.white),
                ),
                SizedBox(height: 9),
                Text(
                  profile?.code ?? '-',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Text(
    title,
    style: const TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w700,
      color: AppTheme.dark,
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 15),
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: const Color(0xFFF0E2D9)),
      borderRadius: BorderRadius.circular(17),
    ),
    child: Column(children: children),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.last = false,
  });
  final IconData icon;
  final String label;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFFFFF1E8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 18, color: const Color(0xFFB94410)),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(fontSize: 12, color: AppTheme.muted),
              ),
            ),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.dark,
                ),
              ),
            ),
          ],
        ),
      ),
      if (!last) const Divider(height: 1, color: Color(0xFFF0EAE5)),
    ],
  );
}
