import 'dart:convert';
import 'dart:typed_data';

import 'package:antinvestor_api_files/antinvestor_api_files.dart' as files;
import 'package:antinvestor_api_profile/antinvestor_api_profile.dart' as pb;
import 'package:antinvestor_auth_runtime/antinvestor_auth_runtime.dart';
import 'package:antinvestor_ui_profile/my_profile.dart';
import 'package:daymark/core/profile_service.dart';
import 'package:daymark/data/database.dart';
import 'package:daymark/shared/widgets.dart';
import 'package:drift/drift.dart' show Value;
import 'package:flutter_image_compress_platform_interface/flutter_image_compress_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/wire_runtime.dart';

class _Runtime extends WireRuntime {
  _Runtime(super.onSend);

  @override
  Future<UserClaims> getUserClaims() async => const UserClaims({'sub': 'john'});
}

/// Splits a Connect stream body into its messages.
List<Uint8List> _messages(Uint8List body) {
  final out = <Uint8List>[];
  for (var at = 0; at < body.length;) {
    final size = ByteData.sublistView(body, at + 1, at + 5).getUint32(0);
    out.add(Uint8List.sublistView(body, at + 5, at + 5 + size));
    at += 5 + size;
  }
  return out;
}

Uint8List _envelope(int flag, List<int> message) => Uint8List.fromList([
  flag,
  ...(ByteData(4)..setUint32(0, message.length)).buffer.asUint8List(),
  ...message,
]);

/// Stands in for the phone's encoder, which leaves out the camera's details.
class _Encoder extends UnsupportedFlutterImageCompress {
  @override
  Future<Uint8List> compressWithList(
    Uint8List image, {
    int minWidth = 1920,
    int minHeight = 1080,
    int quality = 95,
    int rotate = 0,
    int inSampleSize = 1,
    bool autoCorrectionAngle = true,
    CompressFormat format = CompressFormat.jpeg,
    bool keepExif = false,
  }) async => Uint8List.sublistView(image, 5);
}

/// Runs the real Connect clients; only the HTTP exchange is faked.
void main() {
  setUp(() => FlutterImageCompressPlatform.instance = _Encoder());

  final photo = Uint8List.fromList(List.generate(70000, (i) => i % 251));
  late List<Uint8List> uploaded;
  late List<Map<String, String>> saved;
  late List<String> deleted;

  ProfileService service({bool uploadFails = false}) {
    uploaded = [];
    saved = [];
    deleted = [];
    return ProfileService(
      _Runtime((url, body) async {
        if (url.endsWith('/files.v1.FilesService/UploadContent')) {
          uploaded = _messages(body);
          final reply = files.UploadContentResponse(
            mediaId: 'abc123',
            serverName: 'service_file',
          ).writeToBuffer();
          return ApiResponse(
            status: 200,
            headers: const {'content-type': 'application/connect+proto'},
            body: Uint8List.fromList([
              if (!uploadFails) ..._envelope(0, reply),
              ..._envelope(
                2,
                utf8.encode(
                  uploadFails ? '{"error":{"code":"permission_denied"}}' : '{}',
                ),
              ),
            ]),
          );
        }
        if (url.endsWith('/files.v1.FilesService/DeleteContent')) {
          deleted.add(files.DeleteContentRequest.fromBuffer(body).mediaId);
          return ApiResponse(
            status: 200,
            headers: const {'content-type': 'application/proto'},
            body: files.DeleteContentResponse(success: true).writeToBuffer(),
          );
        }
        final request = pb.UpdateRequest.fromBuffer(body);
        expect(request.id, 'john');
        saved.add({
          for (final e in request.properties.fields.entries)
            e.key: e.value.stringValue,
        });
        return ApiResponse(
          status: 200,
          headers: const {'content-type': 'application/proto'},
          body: pb.UpdateResponse().writeToBuffer(),
        );
      }),
    );
  }

  const base = 'https://api.stawi.org/files/v1/public/media/';
  const me = Person(id: 'john', displayName: 'John', avatarUrl: '${base}a/old');

  MyProfileRepository editor(ProfileService service, List<Person> kept) =>
      service.editor(own: () async => me, save: (p) async => kept.add(p));

  test('uploads the photo publicly and puts it on the profile', () async {
    final kept = <Person>[];
    await editor(service(), kept).save(
      photo: PickedImage(bytes: photo, fileName: 'me.jpg'),
    );

    const url = '${base}api.stawi.org/abc123';
    expect(saved, [
      {'avatar_url': url},
    ]);
    expect(kept.single, me.copyWith(avatarUrl: const Value(url)));
    final requests = uploaded.map(files.UploadContentRequest.fromBuffer);
    expect(
      requests.first.metadata.visibility,
      files.MediaMetadata_Visibility.VISIBILITY_PUBLIC,
    );
    expect(
      [for (final r in requests.skip(1)) ...r.chunk],
      photo.sublist(5),
      reason: 'the photo goes up without what the camera saved',
    );
  });

  test('a refused upload leaves the profile alone', () async {
    final kept = <Person>[];
    await expectLater(
      editor(service(uploadFails: true), kept).save(
        photo: PickedImage(bytes: photo, fileName: 'me.jpg'),
      ),
      throwsA(anything),
    );
    expect(saved, isEmpty);
    expect(kept, isEmpty);
  });

  test('a removed photo is gone on the server and on this device', () async {
    final kept = <Person>[];
    await editor(service(), kept).save(removePhoto: true);
    expect(saved, [
      {'avatar_url': ''},
    ]);
    expect(kept.single.avatarUrl, isNull);
    expect(deleted, ['old']);
    expect(kept.single.displayName, 'John');
  });

  test('a removed photo does not fall back to the older field', () {
    Person read(Map<String, String> fields) => ProfileService.personFrom(
      pb.ProfileObject(
        id: 'john',
        properties: pb.Struct(
          fields: [
            for (final MapEntry(:key, :value) in fields.entries)
              MapEntry(key, pb.Value(stringValue: value)),
          ],
        ),
      ),
    );
    expect(read({'avatar': 'old'}).avatarUrl, 'old');
    expect(read({'avatar': 'old', 'avatar_url': ''}).avatarUrl, isNull);
  });

  test("only photos on Stawi's own address are loaded", () {
    String? photoAt(String? url) =>
        PersonAvatar.photoOf(Person(id: 'a', avatarUrl: url));
    expect(photoAt('${base}api.stawi.org/abc123'), isNotNull);
    for (final url in [
      null,
      '',
      'https://tracker.example/pixel.png',
      'https://api.stawi.org.evil.example/files/v1/public/media/a/b',
    ]) {
      expect(photoAt(url), isNull, reason: '$url');
    }
  });
}
