import 'package:flutter_test/flutter_test.dart';
import 'package:gida_jari_mobile/core/utils/json_utils.dart';
import 'package:gida_jari_mobile/features/partner/models/partner_models.dart';
import 'package:gida_jari_mobile/features/profile/models/user_profile_data.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';
import 'package:gida_jari_mobile/modules/client/models/client_models.dart';

void main() {
  test('formatFcfa uses a regular space between thousands', () {
    expect(formatFcfa(42000000), '42 000 000 FCFA');
  });

  test('profile scores accept percentage and fractional values', () {
    expect(
      UserProfileData({'profileScore': 75}).profileScore,
      75,
    );
    expect(
      UserProfileData({'profileScore': 0.75}).profileScore,
      75,
    );
    expect(
      UserProfileData({'completionPercentage': '62%'}).profileScore,
      62,
    );
  });

  test('profile score is calculated from filled fields when API omits it', () {
    final profile = UserProfileData.fromJson({
      'profileType': 'CLIENT_PARTICULIER',
      'nom': 'Dille',
      'prenom': 'Moustapha',
      'adresse': 'Dakar',
      'typeClient': 'PARTICULIER',
      'profileScore': 0,
    });

    expect(profile.profileScore, 100);
  });

  test('profile score is read from nested API values', () {
    final profile = UserProfileData.fromJson({
      'profileType': 'CLIENT_PARTICULIER',
      'data': {
        'completionPercentage': '62%',
      },
    });

    expect(profile.profileScore, 62);
  });

  test('account fallback score uses available account fields', () {
    final compte = Compte.fromJson({
      'id': 'user-1',
      'profileType': 'CLIENT',
      'nom': 'Moustapha Dille',
      'phone': '770000000',
      'email': 'test@example.com',
      'kycLevel': 'NIVEAU_1',
    });

    expect(compte.profileScore, 100);
  });

  test('candidate name prefers the company name', () {
    final candidature = Candidature.fromJson({
      'id': 'cand-1',
      'appelOffre': {'id': 'appel-1', 'titre': 'Construction'},
      'candidat': {
        'id': 'entreprise-1',
        'raisonSociale': 'Entreprise Alpha',
      },
      'montantPropositionFcfa': 42000000,
      'propositionTechnique': 'Proposition',
      'statut': 'SOUMISE',
    });

    expect(candidature.candidat, 'Entreprise Alpha');
  });

  test('statuses and fallback labels are readable', () {
    expect(statutLibelle('APPROUVE'), 'Approuvé');
    expect(statutLibelle('SOUMISE'), 'Envoyée');
    expect(statutLibelle('CODE_INCONNU'), 'Code inconnu');
  });
}
