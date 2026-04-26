import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../models/node_history_model.dart';
import '../models/node_model.dart';
import 'api_service.dart';

class NodeResult {
  const NodeResult({
    required this.success,
    this.message,
    this.data,
    this.statusCode,
  });

  final bool success;
  final String? message;
  final dynamic data;
  final int? statusCode;

  factory NodeResult.success(dynamic data) {
    return NodeResult(success: true, data: data);
  }

  factory NodeResult.failure(String message, {int? statusCode}) {
    return NodeResult(success: false, message: message, statusCode: statusCode);
  }
}

class NodeService {
  NodeService({http.Client? client}) : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 30);

  final http.Client _client;

  Future<NodeResult> getNodes({required String token}) async {
    try {
      final response = await _client
          .get(_nodesUri(), headers: _headers(token))
          .timeout(_timeout);

      final body = _decodeResponse(response);
      final items = _extractNodeItems(body);
      final nodes = items.map(_mapNode).toList(growable: false);

      return NodeResult.success(nodes);
    } catch (error) {
      return NodeResult.failure(
        _resolveErrorMessage(error),
        statusCode: _resolveStatusCode(error),
      );
    }
  }

  Future<NodeResult> createNode({
    required String token,
    required String name,
    required String ipAddress,
    required NodeStatus status,
  }) async {
    try {
      final response = await _client
          .post(
            _nodesUri(),
            headers: _headers(token),
            body: jsonEncode({
              'name': name,
              'ipAddress': ipAddress,
              'status': status.value,
            }),
          )
          .timeout(_timeout);

      return NodeResult.success(_decodeResponse(response));
    } catch (error) {
      return NodeResult.failure(
        _resolveErrorMessage(error),
        statusCode: _resolveStatusCode(error),
      );
    }
  }

  Future<NodeResult> updateNodeStatus({
    required String token,
    required String id,
    required NodeStatus status,
  }) async {
    try {
      final response = await _client
          .put(
            _nodeUri(id),
            headers: _headers(token),
            body: jsonEncode({'status': status.value}),
          )
          .timeout(_timeout);

      return NodeResult.success(_decodeResponse(response));
    } catch (error) {
      return NodeResult.failure(
        _resolveErrorMessage(error),
        statusCode: _resolveStatusCode(error),
      );
    }
  }

  Future<NodeResult> getNodeHistory({
    required String token,
    required String id,
  }) async {
    final url = _nodeHistoryUri(id);

    try {
      final response = await _client
          .get(url, headers: _headers(token))
          .timeout(_timeout);

      if (response.statusCode == 404) {
        return NodeResult(
          success: true,
          data: const [],
          message: 'Riwayat belum tersedia',
          statusCode: response.statusCode,
        );
      }

      final body = _decodeResponse(response);
      final items = _extractHistoryItems(body);
      final history = items.map(_mapHistoryEntry).toList(growable: false);

      return NodeResult.success(history);
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        return NodeResult(
          success: true,
          data: const [],
          message: 'Riwayat belum tersedia',
          statusCode: error.statusCode,
        );
      }

      return NodeResult.failure(
        _resolveErrorMessage(error),
        statusCode: error.statusCode,
      );
    } catch (error) {
      return NodeResult.failure(
        _resolveErrorMessage(error),
        statusCode: _resolveStatusCode(error),
      );
    }
  }

  void close() {
    _client.close();
  }

  Uri _nodesUri() {
    return Uri.parse('${ApiService.baseUrl}/nodes');
  }

  Uri _nodeUri(String id) {
    return Uri.parse('${ApiService.baseUrl}/nodes/$id');
  }

  Uri _nodeHistoryUri(String id) {
    return Uri.parse('${ApiService.baseUrl}/nodes/$id/history');
  }

  Map<String, String> _headers(String token) {
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
  }

  dynamic _decodeResponse(http.Response response) {
    final body = _decodeBody(response.body);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw ApiException(
        _extractErrorMessage(body) ?? 'Terjadi kesalahan',
        statusCode: response.statusCode,
      );
    }

    return body;
  }

  dynamic _decodeBody(String source) {
    if (source.isEmpty) {
      return null;
    }

    try {
      return jsonDecode(source);
    } on FormatException {
      return source;
    }
  }

  String? _extractErrorMessage(dynamic body) {
    if (body is Map<String, dynamic>) {
      return (body['message'] ?? body['error'])?.toString();
    }

    if (body is String && body.isNotEmpty) {
      return body;
    }

    return null;
  }

  List<dynamic> _extractNodeItems(dynamic response) {
    if (response is List) {
      return response;
    }

    if (response is Map<String, dynamic>) {
      final candidates = [
        response['data'],
        response['nodes'],
        response['items'],
      ];

      for (final candidate in candidates) {
        if (candidate is List) {
          return candidate;
        }
      }
    }

    throw const FormatException('Format response nodes tidak valid.');
  }

  List<dynamic> _extractHistoryItems(dynamic response) {
    if (response == null) {
      return const [];
    }

    if (response is List) {
      return response;
    }

    if (response is Map<String, dynamic>) {
      final candidates = [
        response['data'],
        response['history'],
        response['items'],
      ];

      for (final candidate in candidates) {
        if (candidate is List) {
          return candidate;
        }

        if (candidate is Map<String, dynamic>) {
          final nestedItems = candidate['history'] ?? candidate['items'];
          if (nestedItems is List) {
            return nestedItems;
          }
        }

        if (candidate is Map) {
          final normalized = Map<String, dynamic>.from(candidate);
          final nestedItems = normalized['history'] ?? normalized['items'];
          if (nestedItems is List) {
            return nestedItems;
          }
        }
      }

      return const [];
    }

    return const [];
  }

  NodeModel _mapNode(dynamic item) {
    if (item is Map<String, dynamic>) {
      return NodeModel.fromJson(item);
    }

    if (item is Map) {
      return NodeModel.fromJson(Map<String, dynamic>.from(item));
    }

    throw const FormatException('Item node tidak valid.');
  }

  NodeHistory _mapHistoryEntry(dynamic item) {
    if (item is Map<String, dynamic>) {
      return NodeHistory.fromJson(item);
    }

    if (item is Map) {
      return NodeHistory.fromJson(Map<String, dynamic>.from(item));
    }

    throw const FormatException('Item history tidak valid.');
  }

  int? _resolveStatusCode(Object error) {
    if (error is ApiException) {
      return error.statusCode;
    }

    return null;
  }

  String _resolveErrorMessage(Object error) {
    if (error is TimeoutException) {
      return 'Server tidak merespon';
    }

    if (error is SocketException || error is http.ClientException) {
      return 'Tidak bisa terhubung ke server';
    }

    if (error is ApiException && error.statusCode == 401) {
      return 'Sesi berakhir. Silakan login kembali.';
    }

    if (error is ApiException) {
      return error.message;
    }

    if (error is FormatException) {
      return error.message;
    }

    return 'Terjadi kesalahan';
  }
}
