import 'package:antinvestor_api_files/antinvestor_api_files.dart' as files;
import 'package:antinvestor_api_profile/antinvestor_api_profile.dart' as pb;
import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:antinvestor_ui_profile/my_profile.dart';
import 'package:drift/drift.dart' show Value;

import '../data/database.dart';
import 'env.dart';
import 'runtime_transport.dart';

/// Accounts live in the Antinvestor profile service. Daymark reads the
/// user's name, handle and photo from it and writes changes back.
class ProfileService {
  ProfileService(this._runtime)
    : _client = pb.ProfileServiceClient(
        RuntimeTransport(runtime: _runtime, baseUrl: Uri.parse(Env.profileUrl)),
      ),
      _files = files.FilesServiceClient(
        RuntimeTransport(
          runtime: _runtime,
          baseUrl: Uri.parse(Env.filesUrl),
          timeout: const Duration(seconds: 90),
        ),
      );

  final AuthRuntime _runtime;
  final pb.ProfileServiceClient _client;
  final files.FilesServiceClient _files;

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

  /// Connects the shared profile screens. [own] gives the profile on this
  /// device and [save] keeps it there after a change.
  MyProfileRepository editor({
    required Future<Person?> Function() own,
    required Future<void> Function(Person person) save,
  }) => MyProfileRepository(
    load: () async {
      final me = await own();
      return me == null
          ? null
          : MyProfile(
              id: me.id,
              name: me.displayName ?? '',
              photoUrl: me.avatarUrl,
            );
    },
    profileClient: () async => _client,
    photos: PublicImages(client: () async => _files, filesUrl: Env.filesUrl),
    onSaved: (update) async {
      final me = await own();
      if (me == null) return;
      final photo = update.photoUrl;
      await save(
        me.copyWith(
          displayName: update.name == null
              ? const Value.absent()
              : Value(update.name),
          avatarUrl: photo == null
              ? const Value.absent()
              : Value(photo.isEmpty ? null : photo),
        ),
      );
    },
  );

  static Person personFrom(pb.ProfileObject p, {String? fallbackName}) {
    String? prop(String key) {
      final v = p.properties.fields[key]?.stringValue;
      return v == null || v.isEmpty ? null : v;
    }

    return Person(
      id: p.id,
      username: p.handle.isEmpty ? null : p.handle,
      displayName: prop('name') ?? fallbackName,
      // An empty photo was removed: do not bring back the older field.
      avatarUrl: p.properties.fields.containsKey('avatar_url')
          ? prop('avatar_url')
          : prop('avatar'),
    );
  }
}
