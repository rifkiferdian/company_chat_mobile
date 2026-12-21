import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class ApiException implements Exception {
  const ApiException(this.message, {this.status});
  final String message;
  final int? status;
}

class ApiClient {
  ApiClient({required this.baseUrl, http.Client? client})
    : _client = client ?? http.Client() {
    final uri = Uri.parse(baseUrl);
    if (!uri.hasAuthority ||
        uri.userInfo.isNotEmpty ||
        uri.hasQuery ||
        uri.hasFragment ||
        (uri.scheme != 'https' && !(kDebugMode && uri.scheme == 'http'))) {
      throw ArgumentError('API_BASE_URL harus HTTPS; HTTP hanya untuk debug.');
    }
  }

  factory ApiClient.configured() => ApiClient(
    baseUrl: const String.fromEnvironment(
      'API_BASE_URL',
      defaultValue: 'https://chat.mannakampus.co.id/api/v1',
    ),
  );

  final String baseUrl;
  final http.Client _client;

  Future<dynamic> request(
    String method,
    String path, {
    String? token,
    Map<String, dynamic>? body,
  }) async {
    final request =
        http.Request(
            method,
            Uri.parse('${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/$path'),
          )
          ..followRedirects = false
          ..headers['Accept'] = 'application/json';
    if (token != null) request.headers['Authorization'] = 'Bearer $token';
    if (body != null) {
      request.headers['Content-Type'] = 'application/json';
      request.body = jsonEncode(body);
    }
    try {
      final response = await (() async {
        final streamed = await _client.send(request);
        return http.Response.fromStream(streamed);
      })().timeout(const Duration(seconds: 20));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final message = response.statusCode == 401
            ? 'Sesi berakhir atau kredensial tidak sesuai.'
            : response.statusCode == 429
            ? 'Terlalu banyak percobaan. Tunggu sebelum mencoba lagi.'
            : response.statusCode >= 500
            ? 'Server sedang bermasalah. Coba kembali.'
            : 'Permintaan tidak dapat diproses (${response.statusCode}).';
        throw ApiException(message, status: response.statusCode);
      }
      dynamic envelope;
      try {
        envelope = jsonDecode(utf8.decode(response.bodyBytes));
      } on FormatException {
        throw const ApiException('Respons server tidak valid.');
      }
      if (envelope is! Map<String, dynamic> || envelope['success'] != true) {
        throw const ApiException('Respons server tidak valid.');
      }
      return envelope['data'];
    } on TimeoutException {
      throw const ApiException('Koneksi terlalu lama. Silakan coba lagi.');
    } on http.ClientException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
      );
    }
  }

  void close() => _client.close();

  Future<Uint8List> personAvatar(String token, int id) async {
    final request =
        http.Request(
            'GET',
            Uri.parse(
              '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/chat/people/$id/avatar',
            ),
          )
          ..followRedirects = false
          ..headers['Authorization'] = 'Bearer $token';
    return (await _sendFileRequest(request)).bodyBytes;
  }

  Future<dynamic> uploadChat(
    String token,
    int conversationId,
    String clientId,
    Uint8List bytes,
    String name,
  ) async {
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse(
              '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/chat/attachments',
            ),
          )
          ..followRedirects = false
          ..headers['Authorization'] = 'Bearer $token'
          ..fields.addAll({
            'conversation_id': '$conversationId',
            'client_message_id': clientId,
          })
          ..files.add(
            http.MultipartFile.fromBytes('file', bytes, filename: name),
          );
    final response = await _sendFileRequest(request);
    return (jsonDecode(utf8.decode(response.bodyBytes))
        as Map<String, dynamic>)['data'];
  }

  Future<Uint8List> attachment(String token, int id) async {
    final request =
        http.Request(
            'GET',
            Uri.parse(
              '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/chat/attachments/$id',
            ),
          )
          ..followRedirects = false
          ..headers['Authorization'] = 'Bearer $token';
    return (await _sendFileRequest(request)).bodyBytes;
  }

  Future<Uint8List> profileAvatar(String token) async {
    final request =
        http.Request(
            'GET',
            Uri.parse(
              '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/profile/avatar',
            ),
          )
          ..followRedirects = false
          ..headers['Authorization'] = 'Bearer $token';
    final response = await _sendFileRequest(request);
    if (!(response.headers['content-type'] ?? '').startsWith('image/')) {
      throw const ApiException('Format foto dari server tidak valid.');
    }
    return response.bodyBytes;
  }

  Future<void> uploadProfileAvatar(
    String token,
    Uint8List bytes,
    String extension,
  ) async {
    final request =
        http.MultipartRequest(
            'POST',
            Uri.parse(
              '${baseUrl.replaceFirst(RegExp(r'/+$'), '')}/profile/avatar',
            ),
          )
          ..followRedirects = false
          ..headers['Authorization'] = 'Bearer $token'
          ..files.add(
            http.MultipartFile.fromBytes(
              'avatar',
              bytes,
              filename: 'avatar.$extension',
            ),
          );
    await _sendFileRequest(request);
  }

  Future<http.Response> _sendFileRequest(http.BaseRequest request) async {
    try {
      final response = await (() async => http.Response.fromStream(
        await _client.send(request),
      ))().timeout(const Duration(seconds: 30));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw ApiException(
          response.statusCode == 413
              ? 'Ukuran file melebihi batas unggah.'
              : response.statusCode == 410
              ? 'File sudah tidak tersedia di server. Salinan yang sudah diunduh tetap dapat dibuka di perangkat.'
              : response.statusCode == 415
              ? 'Format file tidak didukung.'
              : 'File tidak dapat diproses.',
          status: response.statusCode,
        );
      }
      return response;
    } on TimeoutException {
      throw const ApiException('Koneksi terlalu lama. Silakan coba lagi.');
    } on http.ClientException {
      throw const ApiException(
        'Tidak dapat terhubung ke server. Periksa koneksi Anda.',
      );
    }
  }
}
