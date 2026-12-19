import 'dart:typed_data';

import '../../../core/network/api_client.dart';
import '../../auth/application/session_controller.dart';

class StaffProfile {
  StaffProfile.fromJson(Map<String, dynamic> json)
    : name = json['name'] as String,
      code = json['employee_code'] as String,
      email = json['email'] as String? ?? '',
      department = json['department'] as String? ?? '',
      jobTitle = json['job_title'] as String? ?? '',
      hasAvatar = json['avatar_url'] != null;
  final String name, code, email, department, jobTitle;
  final bool hasAvatar;
  String get initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .where((p) => p.isNotEmpty)
      .map((p) => String.fromCharCode(p.runes.first))
      .join()
      .toUpperCase();
}

class ProfileDevice {
  ProfileDevice.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      current = json['is_current'] as bool,
      name = json['device_name'] as String? ?? 'Perangkat',
      ip = json['ip_address'] as String? ?? '';
  final int id;
  final bool current;
  final String name, ip;
}

class ProfileData {
  ProfileData(this.profile, this.outlets, this.devices);
  final StaffProfile profile;
  final List<String> outlets;
  final List<ProfileDevice> devices;
}

class ProfileRepository {
  ProfileRepository(this.session);
  final SessionController session;
  Future<ProfileData> load() async {
    final results = await Future.wait([
      session.authenticated('GET', 'profile'),
      session.authenticated('GET', 'profile/sessions'),
      session.authenticated('GET', 'dashboard'),
    ]);
    return ProfileData(
      StaffProfile.fromJson(results[0] as Map<String, dynamic>),
      ((results[2] as Map<String, dynamic>)['outlets'] as List)
          .map((e) => (e as Map<String, dynamic>)['name'] as String)
          .toList(),
      (results[1] as List)
          .map((e) => ProfileDevice.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<Uint8List?> avatar() async {
    try {
      return await session.authorized(session.api.profileAvatar);
    } on ApiException catch (e) {
      if (e.status == 404) return null;
      rethrow;
    }
  }

  Future<void> upload(Uint8List bytes, String extension) async {
    if (bytes.length > 5 * 1024 * 1024) {
      throw const ApiException('Foto maksimal 5 MB.');
    }
    if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
      throw const ApiException('Gunakan foto JPG, PNG, atau WEBP.');
    }
    await session.authorized(
      (token) => session.api.uploadProfileAvatar(token, bytes, extension),
    );
  }
}
