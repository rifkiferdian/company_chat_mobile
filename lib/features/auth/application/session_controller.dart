import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../../core/network/api_client.dart';
import '../data/session_store.dart';

enum SessionStatus { starting, signedOut, signedIn, unavailable }

class SessionController extends ChangeNotifier {
  SessionController(this.api, this.store);
  final ApiClient api;
  final SessionStore store;
  SessionStatus status = SessionStatus.starting;
  String? error;
  String? _token;
  DateTime? _expiresAt;
  Future<void>? _refreshing;
  bool _disposed = false;
  int? _userId;
  int _accountEpoch = 0;
  int get accountEpoch => _accountEpoch;
  int? get userId => _userId;

  void _captureUser(dynamic data) {
    if (data is Map && data['user'] is Map) {
      final id = data['user']['id'];
      if (id is int && id > 0) _userId = id;
    }
  }

  Future<int> requireUserId() async {
    if (status != SessionStatus.signedIn) {
      throw const ApiException('Silakan login kembali.', status: 401);
    }
    if (_userId == null) await authenticated('GET', 'auth/me');
    if (_userId == null) {
      throw const ApiException('Identitas akun belum tersedia.');
    }
    return _userId!;
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<void> restore() async {
    _accountEpoch++;
    _userId = null;
    status = SessionStatus.starting;
    error = null;
    _changed();
    try {
      final saved = await store.read();
      if (saved == null) {
        status = SessionStatus.signedOut;
        _changed();
        return;
      }
      final data = jsonDecode(saved) as Map<String, dynamic>;
      _token = data['token'] as String;
      _expiresAt = DateTime.parse(data['expires_at'] as String);
      if (!_expiresAt!.isAfter(DateTime.now())) {
        await _invalidate();
        return;
      }
      await authenticated('GET', 'auth/me');
      status = SessionStatus.signedIn;
      _changed();
    } on ApiException catch (e) {
      if (e.status == 401) {
        await _invalidate();
        return;
      }
      error = e.message;
      status = SessionStatus.unavailable;
      _changed();
    } on FormatException {
      await _invalidate();
    } on TypeError {
      await _invalidate();
    } catch (_) {
      error = 'Sesi tidak dapat dibaca. Silakan coba lagi.';
      status = SessionStatus.unavailable;
      _changed();
    }
  }

  Future<void> login(String identity, String password) async {
    final data = await api.request(
      'POST',
      'auth/login',
      body: {
        'identity': identity.trim(),
        'password': password,
        'client_type': 'mobile',
      },
    );
    _accountEpoch++;
    _userId = null;
    _captureUser(data);
    await _save(data as Map<String, dynamic>);
    status = SessionStatus.signedIn;
    error = null;
    _changed();
  }

  Future<void> _save(Map<String, dynamic> data) async {
    final token = data['access_token'] as String;
    final ttl = data['expires_in'] as int;
    if (token.isEmpty || ttl <= 0) {
      throw const ApiException('Respons sesi tidak valid.');
    }
    final expires = DateTime.now().add(Duration(seconds: ttl));
    // Rotation already invalidated the previous token: retain the new one in memory
    // even when persistent storage temporarily fails, and never reuse the old one.
    _token = token;
    _expiresAt = expires;
    try {
      await store.write(
        jsonEncode({
          'token': token,
          'expires_at': expires.toUtc().toIso8601String(),
        }),
      );
    } catch (_) {
      throw const ApiException(
        'Sesi tidak dapat disimpan dengan aman. Coba kembali.',
      );
    }
  }

  Future<void> _refresh() async {
    final data = await api.request('POST', 'auth/refresh', token: _token);
    await _save(data as Map<String, dynamic>);
  }

  Future<dynamic> authenticated(
    String method,
    String path, {
    Map<String, dynamic>? body,
  }) async {
    final epoch = _accountEpoch;
    final result = await authorized(
      (token) => api.request(method, path, token: token, body: body),
    );
    if (epoch == _accountEpoch && method == 'GET' && path == 'auth/me') {
      _captureUser(result);
    }
    return result;
  }

  Future<T> authorized<T>(Future<T> Function(String token) action) async {
    if (_token == null || _expiresAt == null) {
      throw const ApiException('Silakan login kembali.', status: 401);
    }
    try {
      if (!_expiresAt!.isAfter(DateTime.now())) {
        await _invalidate();
        throw const ApiException(
          'Sesi berakhir. Silakan login kembali.',
          status: 401,
        );
      }
      if (_expiresAt!.difference(DateTime.now()) < const Duration(minutes: 5)) {
        final refresh = _refreshing ??= _refresh();
        try {
          await refresh;
        } finally {
          if (identical(_refreshing, refresh)) _refreshing = null;
        }
      }
      return await action(_token!);
    } on ApiException catch (e) {
      if (e.status == 401) await _invalidate();
      rethrow;
    }
  }

  Future<void> logout() async {
    // Only discard the local token after revocation, or when the server confirms 401.
    try {
      await authenticated('POST', 'auth/logout');
    } on ApiException catch (e) {
      if (e.status != 401) rethrow;
    }
    await _invalidate();
  }

  Future<void> _invalidate() async {
    _accountEpoch++;
    _userId = null;
    _token = null;
    _expiresAt = null;
    try {
      await store.clear();
    } finally {
      status = SessionStatus.signedOut;
      _changed();
    }
  }

  @override
  void dispose() {
    _accountEpoch++;
    _userId = null;
    status = SessionStatus.signedOut;
    _disposed = true;
    api.close();
    super.dispose();
  }
}
