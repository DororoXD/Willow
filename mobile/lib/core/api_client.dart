import 'dart:async';
import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;

import 'config.dart';

class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, [this.statusCode]);

  bool get isOffline => statusCode == null;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient._();
  static final ApiClient instance = ApiClient._();

  final _http = http.Client();

  Future<Map<String, String>> _headers() async {
    final token = await FirebaseAuth.instance.currentUser?.getIdToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Uri _uri(String path, [Map<String, String>? query]) =>
      Uri.parse('${AppConfig.apiBaseUrl}$path').replace(queryParameters: query);

  Future<dynamic> get(String path, {Map<String, String>? query}) =>
      _send(() async => _http.get(_uri(path, query), headers: await _headers()));

  Future<dynamic> post(String path, [Map<String, dynamic>? body]) => _send(() async =>
      _http.post(_uri(path), headers: await _headers(), body: jsonEncode(body ?? {})));

  Future<dynamic> patch(String path, Map<String, dynamic> body) => _send(() async =>
      _http.patch(_uri(path), headers: await _headers(), body: jsonEncode(body)));

  Future<dynamic> delete(String path) =>
      _send(() async => _http.delete(_uri(path), headers: await _headers()));

  Future<dynamic> _send(Future<http.Response> Function() request) async {
    final http.Response res;
    try {
      res = await request().timeout(AppConfig.requestTimeout);
    } on TimeoutException {
      throw ApiException('The server took too long to respond.');
      } catch (_) {
        throw ApiException(
        "Can't connect to Willow. Check your internet connection and try again.",
        );
      }

     dynamic decoded;
    try {
      decoded = res.body.isEmpty ? null : jsonDecode(res.body);
    } on FormatException {
        throw ApiException(
        'Something went wrong on the server (${res.statusCode}). Please try again later.',
        res.statusCode,
        );
      }
    if (res.statusCode >= 200 && res.statusCode < 300) return decoded;

    final msg = decoded is Map && decoded['error'] != null
        ? decoded['error'].toString()
        : 'Request failed (${res.statusCode})';
    throw ApiException(msg, res.statusCode);
  }
}