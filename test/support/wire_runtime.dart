import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:flutter/foundation.dart';

/// An auth runtime whose HTTP calls are answered by [onSend].
class WireRuntime implements AuthRuntime {
  WireRuntime(this.onSend);

  Future<ApiResponse> Function(String url, Uint8List body) onSend;

  @override
  Future<ApiResponse> send(
    String path, {
    String method = 'GET',
    Map<String, String>? headers,
    Object? body,
    Duration? timeout,
  }) => onSend(path, body as Uint8List? ?? Uint8List(0));

  @override
  Future<void> logout() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
