import '../../auth/application/session_controller.dart';

class Announcement {
  Announcement.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      title = json['title'] as String,
      body = json['content'] as String,
      outlet = json['outlet_id'] == null ? null : json['outlet_name'] as String,
      publishedAt = DateTime.parse(json['published_at'] as String).toLocal();
  final int id;
  final String title, body;
  final String? outlet;
  final DateTime publishedAt;
  String get summary => body;
  // The API has no per-user read marker; do not invent unread/new badges.
  bool get newItem => false;
  String get date {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    return '${publishedAt.day} ${months[publishedAt.month - 1]} ${publishedAt.year}';
  }
}

class AnnouncementPageData {
  AnnouncementPageData.fromJson(Map<String, dynamic> json)
    : items = (json['items'] as List)
          .map((e) => Announcement.fromJson(e as Map<String, dynamic>))
          .toList(),
      hasMore = json['has_more'] as bool,
      cursor = json['next_cursor'] as int;
  final List<Announcement> items;
  final bool hasMore;
  final int cursor;
}

class AnnouncementRepository {
  AnnouncementRepository(this.session);
  final SessionController session;
  Future<AnnouncementPageData> list({
    String query = '',
    int filter = 0,
    int? before,
  }) async {
    final params = <String, String>{
      'q': query.trim(),
      if (filter == 1) 'outlet': 'global',
      if (filter == 2) 'outlet': 'mine',
      if (before != null) 'before_id': '$before',
    };
    return AnnouncementPageData.fromJson(
      await session.authenticated(
        'GET',
        'mobile/announcements?${Uri(queryParameters: params).query}',
      ) as Map<String, dynamic>,
    );
  }

  Future<Announcement> detail(int id) async => Announcement.fromJson(
    await session.authenticated('GET', 'mobile/announcements/$id')
        as Map<String, dynamic>,
  );
}
