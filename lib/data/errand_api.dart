import 'dart:async';
import 'dart:convert';

import 'session_persistence.dart';

import 'dart:math';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../models/proof_image.dart';

import 'session_memory.dart' if (dart.library.js_interop) 'session_web.dart';

class ErrandApi {
  ErrandApi({
    required this.url,
    http.Client? client,
    this.persistence,
    this.requestTimeout = const Duration(seconds: 75),
  }) : client = client ?? http.Client(),
       token = readSession() {
    try {
      _pending.addAll(
        Map<String, String>.from(jsonDecode(readPending() ?? '{}') as Map),
      );
    } catch (_) {
      /* A damaged journal must not block startup. */
    }
  }

  final SessionPersistence? persistence;
  final Duration requestTimeout;
  Future<void>? _restoring;
  Future<void> _writes = Future.value();
  String? storageWarning;
  int _generation = 0;

  Future<void> restoreSession() => _restoring ??= _restoreSession();
  Future<void> _restoreSession() async {
    if (persistence == null) return;
    final generation = _generation;
    try {
      final raw = await persistence!.read().timeout(const Duration(seconds: 5));
      if (raw == null || generation != _generation) return;
      final document = jsonDecode(raw) as Map<String, dynamic>;
      if (document['endpoint'] != url) return;
      token = document['token'] as String?;
      _pending.addAll(
        Map<String, String>.from(document['pending'] as Map? ?? {}),
      );
    } catch (_) {
      storageWarning =
          'Saved sign-in could not be read. You can sign in again.';
    }
  }

  Future<void> _persist() {
    if (persistence == null) return Future.value();
    final value = jsonEncode({
      'endpoint': url,
      'token': token,
      'pending': _pending,
    });
    _writes = _writes.then((_) async {
      try {
        await persistence!.write(value).timeout(const Duration(seconds: 5));
        storageWarning = null;
      } catch (_) {
        storageWarning = 'Device storage is unavailable. Sign-in and retry protection may not survive an app restart.';
      }
    });
    return _writes;
  }

  Future<void> flushSession() => _writes;

  final String url;
  final http.Client client;
  String? token;
  final Map<String, String> _pending = {};
  final Set<String> _inFlight = {};
  static const _readActions = {
    'health',
    'state',
    'login',
    'register',
    'demo',
    'logout',
    'placeSearch',
    'roadRoute',
  };
  void _savePending() => savePending(jsonEncode(_pending));
  String _requestId(String key) => _pending.putIfAbsent(key, () {
    final random = Random.secure();
    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  });

  Future<Map<String, dynamic>> call(
    String action, [
    Map<String, dynamic> data = const {},
  ]) async {
    await restoreSession();
    final generation = _generation;
    final key = token != null && !_readActions.contains(action)
        ? jsonEncode([url, token, action, data])
        : null;
    if (key != null && !_inFlight.add(key)) {
      throw StateError('This action is still saving. Please wait.');
    }
    final requestId = key == null ? null : _requestId(key);
    if (key != null) {
      _savePending();
      await _persist();
    }
    try {
      if (generation != _generation) {
        throw StateError('Session changed. Please try again.');
      }
      final response = await client
          .post(
            Uri.parse(url),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'action': action,
              ...data,
              'requestId': ?requestId,
            }),
          )
          .timeout(requestTimeout);
      if (generation != _generation) {
        throw StateError('Session changed. Please try again.');
      }
      if (response.statusCode == 401 &&
          !{'login', 'register', 'demo'}.contains(action)) {
        clearSession();
        await flushSession();
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Unexpected API response');
      }
      if (response.statusCode >= 400) {
        if (key != null && response.statusCode < 500) {
          _pending.remove(key);
          _savePending();
          await _persist();
        }
        throw StateError(body['error'] as String? ?? 'Could not save changes.');
      }
      if (body['token'] is String) {
        token = body['token'] as String;
        saveSession(token);
      }
      if (key != null) {
        _pending.remove(key);
        _savePending();
      }
      if (key != null || body['token'] is String) {
        await _persist();
      }
      return body;
    } on StateError {
      rethrow;
    } catch (_) {
      throw StateError(
        key == null
            ? 'Cannot connect. Check your internet connection and try again.'
            : 'Connection interrupted. Your change may already be saved. Retry the same action to check safely; it will not be applied twice.',
      );
    } finally {
      if (key != null) _inFlight.remove(key);
    }
  }

  void clearSession() {
    _generation++;
    _pending.clear();
    _savePending();
    token = null;
    saveSession(null);
    unawaited(_persist());
  }

  Future<Map<String, dynamic>> upload(
    String action,
    Map<String, String> fields,
    Map<String, SelectedProof> files,
  ) async {
    await restoreSession();
    final generation = _generation;
    try {
      final request = http.MultipartRequest('POST', Uri.parse(url))
        ..headers.addAll({if (token != null) 'Authorization': 'Bearer $token'})
        ..fields.addAll({'action': action, ...fields});
      for (final entry in files.entries) {
        request.files.add(
          http.MultipartFile.fromBytes(
            entry.key,
            entry.value.bytes,
            filename: entry.value.name,
          ),
        );
      }
      final response = await http.Response.fromStream(
        await client.send(request).timeout(const Duration(seconds: 45)),
      ).timeout(const Duration(seconds: 45));
      if (generation != _generation) {
        throw StateError('Session changed. Please try again.');
      }
      if (response.statusCode == 401) {
        clearSession();
        await flushSession();
      }
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is! Map<String, dynamic>) {
        throw const FormatException('Unexpected API response');
      }
      if (response.statusCode >= 400) {
        throw StateError(body['error'] as String? ?? 'Could not save proof.');
      }
      return body;
    } on StateError {
      rethrow;
    } catch (_) {
      throw StateError(
        'Upload failed. Check your connection, then try again. Your selected images are still here.',
      );
    }
  }

  Future<Uint8List> proofBytes(String id) async {
    await restoreSession();
    try {
      final uri = Uri.parse(url)
          .replace(queryParameters: {'action': 'proofFile', 'id': id});
      final response = await client
          .get(
            uri,
            headers: {if (token != null) 'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 20));
      if (response.statusCode >= 400) {
        if (response.statusCode == 401) {
          clearSession();
          await flushSession();
        }
        throw StateError(
          'Proof image unavailable. Refresh the errand or sign in again.',
        );
      }
      if (!(response.headers['content-type'] ?? '').startsWith('image/')) {
        throw StateError('Could not load the proof image.');
      }
      return response.bodyBytes;
    } on StateError {
      rethrow;
    } catch (_) {
      throw StateError(
        'Could not load the proof image. Check your connection and try again.',
      );
    }
  }

  void close() => client.close();
}
