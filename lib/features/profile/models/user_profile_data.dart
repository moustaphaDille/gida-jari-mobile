import '../../../shared/models/user_profile.dart';
import '../../auth/models/profile_type_api.dart';
import '../../../core/utils/json_utils.dart';

class UserProfileData {
  final Map<String, dynamic> values;

  const UserProfileData(this.values);

  String? get id => values['id'] as String?;
  String? get nom => values['nom'] as String?;
  String? get prenom => values['prenom'] as String?;
  String? get nomAffiche {
    final parts = [prenom, nom].whereType<String>().where((v) => v.isNotEmpty);
    return parts.isEmpty ? null : parts.join(' ');
  }

  String? get profileTypeValue => values['profileType'] as String?;
  ProfileType? get profileType {
    final value = profileTypeValue;
    if (value == null) return null;
    try {
      return profileTypeFromApi(value);
    } on ArgumentError {
      return null;
    }
  }

  String get displayRole => profileType?.label ?? 'Profil';
  double get profileScore {
    const scoreKeys = [
      'profileScore',
      'profileCompletion',
      'profileCompletionPercentage',
      'profileCompleteness',
      'completionPercentage',
      'completion',
      'completionRate',
      'completionScore',
      'scoreCompletion',
      'tauxCompletion',
      'tauxCompletude',
      'pourcentageCompletion',
      'profilCompletion',
      'profilCompleteness',
      'score',
    ];
    for (final key in scoreKeys) {
      if (values.containsKey(key)) {
        final score = jProfileScore(values[key]);
        if (score > 0) return score;
      }
    }

    final nested = [
      values['profile'],
      values['profil'],
      values['data'],
      values['compte'],
    ].whereType<Map>();
    for (final map in nested) {
      final score = jProfileScore(map);
      if (score > 0) return score;
    }

    const fieldsByType = <ProfileType, List<String>>{
      ProfileType.client: ['nom', 'prenom', 'adresse', 'typeClient'],
      ProfileType.artisan: [
        'nom',
        'prenom',
        'corpsDeMetier',
        'zoneIntervention',
        'tarifJournalierFcfa',
        'disponibilite',
        'badge',
      ],
      ProfileType.architecteIngenieur: [
        'nom',
        'prenom',
        'specialite',
        'numeroOrdre',
        'agrementMinisteriel',
        'grilleTarifaireJson',
      ],
      ProfileType.entrepriseBtp: [
        'nomCommercial',
        'nif',
        'rccm',
        'domaineActivite',
        'effectif',
      ],
      ProfileType.fournisseurMateriaux: [
        'nomBoutique',
        'nif',
        'categories',
        'zonesLivraison',
        'fraisLivraisonFcfa',
      ],
      ProfileType.ongInstitution: [
        'raisonSociale',
        'nifOuRccm',
        'typeOrganisation',
        'statutLegal',
        'oddCible',
        'logoUrl',
      ],
    };
    final fields = fieldsByType[profileType] ?? const <String>[];
    if (fields.isEmpty) return 0;
    final filled = fields.where((field) {
      final value = values[field];
      return value != null && value.toString().trim().isNotEmpty;
    }).length;
    return (filled * 100 / fields.length).roundToDouble();
  }

  factory UserProfileData.fromJson(Map<String, dynamic> json) {
    final values = Map<String, dynamic>.from(json);
    for (final key in ['profile', 'profil', 'data', 'compte']) {
      final nested = json[key];
      if (nested is Map) {
        values.addAll(Map<String, dynamic>.from(nested));
      }
    }
    return UserProfileData(values);
  }
}
