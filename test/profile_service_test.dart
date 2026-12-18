import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:gida_jari_mobile/core/network/api_client.dart';
import 'package:gida_jari_mobile/core/storage/token_storage.dart';
import 'package:gida_jari_mobile/features/profile/services/profile_service.dart';
import 'package:gida_jari_mobile/shared/models/user_profile.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _TokenStorage extends TokenStorage {
  @override
  Future<String?> readAccessToken() async => 'test-token';
}

void main() {
  test('updates client profile and common fields at their Swagger paths',
      () async {
    final requests = <http.Request>[];
    final api = ApiClient(
      _TokenStorage(),
      client: MockClient((request) async {
        requests.add(request);
        return http.Response('{"id":"client-1"}', 200);
      }),
    );

    await ProfileService(api).updateProfile(
      profileType: ProfileType.client,
      profileFields: {'typeClient': 'PARTICULIER'},
      commonFields: {'ville': 'Niamey'},
    );

    expect(
      requests.map((request) => request.url.path),
      [
        '/api/clients/complete-profile',
        '/api/compte/profil-commun',
      ],
    );
    expect(jsonDecode(requests[0].body), {'typeClient': 'PARTICULIER'});
    expect(jsonDecode(requests[1].body), {'ville': 'Niamey'});
    expect(
      requests.every(
        (request) => request.headers['authorization'] == 'Bearer test-token',
      ),
      isTrue,
    );
  });

  test('updates expert tariff grid as the JSON string documented by Swagger',
      () async {
    final requests = <http.Request>[];
    final api = ApiClient(
      _TokenStorage(),
      client: MockClient((request) async {
        requests.add(request);
        return http.Response('{"id":"expert-1"}', 200);
      }),
    );
    const tariffGrid = '{"consultation":50000}';

    await ProfileService(api).updateProfile(
      profileType: ProfileType.architecteIngenieur,
      profileFields: {'specialite': 'Architecture'},
      commonFields: const {},
      expertTariffGridJson: tariffGrid,
    );

    expect(
      requests.map((request) => request.url.path),
      [
        '/api/experts/complete-profile',
        '/api/experts/grille-tarifaire',
      ],
    );
    expect(jsonDecode(requests.last.body), tariffGrid);
  });

  for (final role in <(ProfileType, String, String)>[
    (ProfileType.artisan, '/api/artisans/complete-profile', 'corpsDeMetier'),
    (
      ProfileType.entrepriseBtp,
      '/api/entreprises-btp/complete-profile',
      'nomCommercial'
    ),
    (
      ProfileType.fournisseurMateriaux,
      '/api/fournisseurs/complete-profile',
      'nomBoutique'
    ),
  ]) {
    test('updates ${role.$1.name} and common profile fields', () async {
      final requests = <http.Request>[];
      final api = ApiClient(
        _TokenStorage(),
        client: MockClient((request) async {
          requests.add(request);
          return http.Response('{"id":"profile-1"}', 200);
        }),
      );

      await ProfileService(api).updateProfile(
        profileType: role.$1,
        profileFields: {role.$3: 'value'},
        commonFields: {'paysResidence': 'Niger'},
      );

      expect(
        requests.map((request) => request.url.path),
        [role.$2, '/api/compte/profil-commun'],
      );
      expect(jsonDecode(requests.first.body), {role.$3: 'value'});
      expect(
        jsonDecode(requests.last.body),
        {'paysResidence': 'Niger'},
      );
    });
  }
}
