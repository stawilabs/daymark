import 'package:antinvestor_api_profile/antinvestor_api_profile.dart' as pb;
import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';

import '../data/database.dart';
import 'env.dart';
import 'runtime_transport.dart';

/// Accounts live in the Antinvestor profile service. Daymark reads the
/// user's name, handle and avatar from it and writes name changes back.
class ProfileService {
  ProfileService(this._runtime)
    : _client = pb.ProfileServiceClient(
        RuntimeTransport(runtime: _runtime, baseUrl: Uri.parse(Env.profileUrl)),
      );

  final AuthRuntime _runtime;
  final pb.ProfileServiceClient _client;

  /// The signed-in user's profile. Falls back to ID token claims when the
  /// profile service cannot be reached, so sync is never blocked by it.
  Future<Person> me() async {
    final claims = await _runtime.getUserClaims();
    final id = claims.sub;
    if (id == null) throw StateError('Not signed in');
    try {
      final res = await _client.getById(pb.GetByIdRequest(id: id));
      return personFrom(res.data, fallbackName: claims.name);
    } catch (_) {
      return Person(
        id: id,
        username: claims.raw['preferred_username'] as String?,
        displayName: claims.name,
        avatarUrl: claims.picture,
      );
    }
  }

  Future<void> updateName(String name) async {
    final claims = await _runtime.getUserClaims();
    final properties = pb.Struct()
      ..fields['name'] = (pb.Value()..stringValue = name.trim());
    await _client.update(
      pb.UpdateRequest(id: claims.sub, properties: properties),
    );
  }

  static Person personFrom(pb.ProfileObject p, {String? fallbackName}) {
    String? prop(String key) {
      final v = p.properties.fields[key]?.stringValue;
      return v == null || v.isEmpty ? null : v;
    }

    return Person(
      id: p.id,
      username: p.handle.isEmpty ? null : p.handle,
      displayName: prop('name') ?? fallbackName,
      avatarUrl: prop('avatar_url') ?? prop('avatar'),
    );
  }
}
