import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../app/session_scope.dart';

/// Fetches only a fixed authenticated API route; remote avatar URLs are not trusted.
class StaffAvatar extends StatefulWidget {
  const StaffAvatar({
    super.key,
    this.userId,
    required this.radius,
    required this.backgroundColor,
    required this.child,
  });
  final int? userId;
  final double radius;
  final Color backgroundColor;
  final Widget child;
  @override
  State<StaffAvatar> createState() => _StaffAvatarState();
}

class _StaffAvatarState extends State<StaffAvatar> {
  Future<Uint8List?>? _photo;
  bool _started = false;
  Future<Uint8List?> _fetch() async {
    if (widget.userId == null) return null;
    final session = SessionScope.of(context);
    try {
      return await session.authorized(
        (token) => session.api.personAvatar(token, widget.userId!),
      );
    } catch (_) {
      return null;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_started) {
      _started = true;
      _photo = _fetch();
    }
  }

  @override
  void didUpdateWidget(covariant StaffAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userId != widget.userId) _photo = _fetch();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: _photo,
    builder: (context, snapshot) => CircleAvatar(
      radius: widget.radius,
      backgroundColor: widget.backgroundColor,
      backgroundImage: snapshot.data == null
          ? null
          : MemoryImage(snapshot.data!),
      onBackgroundImageError: snapshot.data == null ? null : (_, _) {},
      child: snapshot.data == null ? widget.child : null,
    ),
  );
}
