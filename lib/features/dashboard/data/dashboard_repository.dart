import '../../auth/application/session_controller.dart';

class DashboardData {
  DashboardData.fromJson(Map<String, dynamic> json)
    : name = (json['user'] as Map<String, dynamic>)['name'] as String,
      employeeCode =
          (json['user'] as Map<String, dynamic>)['employee_code'] as String,
      department =
          (json['user'] as Map<String, dynamic>)['department'] as String?,
      jobTitle = (json['user'] as Map<String, dynamic>)['job_title'] as String?,
      unread =
          (json['stats'] as Map<String, dynamic>)['unread_messages'] as int,
      conversations =
          (json['stats'] as Map<String, dynamic>)['conversations'] as int,
      outlets = (json['outlets'] as List)
          .map((e) => (e as Map<String, dynamic>)['name'] as String)
          .toList(),
      announcements = (json['announcements'] as List)
          .map((e) => DashboardAnnouncement.fromJson(e as Map<String, dynamic>))
          .toList();
  final String name, employeeCode;
  final String? department, jobTitle;
  final int unread, conversations;
  final List<String> outlets;
  final List<DashboardAnnouncement> announcements;
  String get initials => name
      .trim()
      .split(RegExp(r'\s+'))
      .take(2)
      .map((p) => p.isEmpty ? '' : String.fromCharCode(p.runes.first))
      .join()
      .toUpperCase();
}

class DashboardAnnouncement {
  DashboardAnnouncement.fromJson(Map<String, dynamic> json)
    : title = json['title'] as String,
      content = json['content'] as String,
      outlet = json['outlet_name'] as String;
  final String title, content, outlet;
}

class DashboardRepository {
  DashboardRepository(this.session);
  final SessionController session;
  Future<DashboardData> load() async => DashboardData.fromJson(
    await session.authenticated('GET', 'dashboard') as Map<String, dynamic>,
  );
}
