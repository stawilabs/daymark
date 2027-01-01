import 'dart:async';
import 'dart:typed_data';

import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:connectrpc/connect.dart' as connect;
import 'package:connectrpc/protobuf.dart' as connect_protobuf;
import 'package:connectrpc/protocol/connect.dart' as connect_protocol;

/// Connect transport whose HTTP calls go through [AuthRuntime.send], so
/// Antinvestor services are called with the runtime's own (possibly
/// DPoP-bound) token. `send` returns error responses instead of throwing, so
/// Connect errors keep their code, message and details. Requests and replies are
/// sent whole, so streams suit small uploads, not long-lived calls.
class RuntimeTransport implements connect.Transport {
  RuntimeTransport({
    required AuthRuntime runtime,
    required Uri baseUrl,
    Duration? timeout,
  }) : _delegate = connect_protocol.Transport(
         baseUrl: baseUrl.toString(),
         codec: const connect_protobuf.ProtoCodec(),
         httpClient: _httpClient(runtime, baseUrl, timeout),
       );

  final connect.Transport _delegate;

  @override
  Future<connect.UnaryResponse<I, O>> unary<I extends Object, O extends Object>(
    connect.Spec<I, O> spec,
    I input, [
    connect.CallOptions? options,
  ]) => _delegate.unary(spec, input, options);

  @override
  Future<connect.StreamResponse<I, O>>
  stream<I extends Object, O extends Object>(
    connect.Spec<I, O> spec,
    Stream<I> input, [
    connect.CallOptions? options,
  ]) => _delegate.stream(spec, input, options);

  static connect.HttpClient _httpClient(
    AuthRuntime runtime,
    Uri baseUrl,
    Duration? timeout,
  ) => (connect.HttpRequest req) async {
    final body = await _collect(req.body);
    final url = Uri.parse(req.url);
    final res = await runtime.send(
      url.hasScheme ? url.toString() : baseUrl.resolveUri(url).toString(),
      method: req.method,
      headers: {for (final h in req.header.entries) h.name: h.value},
      body: body,
      timeout: timeout,
    );
    final headers = connect.Headers();
    final unpacked = res.headers.keys.any(
      (name) => name.toLowerCase() == 'content-encoding',
    );
    res.headers.forEach((name, value) {
      final lower = name.toLowerCase();
      // The platform HTTP client has already unpacked the body but leaves
      // the headers, which Connect would refuse ("unsupported response
      // encoding") or unpack a second time.
      if (lower == 'content-encoding') return;
      // After unpacking, content-length still counts the compressed bytes,
      // and Connect rejects the reply ("promised N bytes, received M").
      if (unpacked && lower == 'content-length') return;
      headers.add(name, value);
    });
    return connect.HttpResponse(
      res.status,
      headers,
      Stream<Uint8List>.value(res.body),
      connect.Headers(),
    );
  };

  static Future<Uint8List> _collect(Stream<Uint8List>? body) async {
    if (body == null) return Uint8List(0);
    final builder = BytesBuilder(copy: false);
    await for (final chunk in body) {
      builder.add(chunk);
    }
    return builder.takeBytes();
  }
}
