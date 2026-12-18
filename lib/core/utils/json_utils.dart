import 'package:intl/intl.dart';

/// Petits utilitaires de lecture JSON : le backend peut renvoyer null ou un
/// type inattendu, l'app ne doit jamais planter pour ça.
String jStr(Object? v) => v?.toString() ?? '';

int jInt(Object? v) => v is num ? v.toInt() : int.tryParse(jStr(v)) ?? 0;

double jDouble(Object? v) =>
    v is num ? v.toDouble() : double.tryParse(jStr(v)) ?? 0;

double jProfileScore(Object? v) {
  if (v is Map) {
    const keys = [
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
    for (final key in keys) {
      if (v.containsKey(key)) {
        final score = jProfileScore(v[key]);
        if (score > 0) return score;
      }
    }
    for (final value in v.values) {
      if (value is Map) {
        final score = jProfileScore(value);
        if (score > 0) return score;
      }
    }
  }
  final text = jStr(v).replaceAll('%', '').trim();
  var score = double.tryParse(text) ?? 0;
  if (!score.isFinite) score = 0;
  if (score >= 0 && score <= 1) score *= 100;
  return score.clamp(0, 100).toDouble();
}

bool jBool(Object? v) => v == true || v?.toString().toLowerCase() == 'true';

DateTime? jDate(Object? v) => DateTime.tryParse(jStr(v))?.toLocal();

Map<String, dynamic>? jMap(Object? v) =>
    v is Map ? Map<String, dynamic>.from(v) : null;

List<Map<String, dynamic>> jMapList(Object? v) => v is List
    ? v.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList()
    : <Map<String, dynamic>>[];

/// Nom affichable d'un utilisateur renvoyé par le backend (prénom + nom).
String jPersonName(Object? user) {
  final m = jMap(user);
  if (m == null) return '';
  final full = [jStr(m['prenom']), jStr(m['nom'])]
      .where((p) => p.trim().isNotEmpty)
      .join(' ');
  if (full.isNotEmpty) return full;
  return jStr(m['nomAffiche'] ?? m['raisonSociale'] ?? m['nomEntreprise']);
}

String formatFcfa(num amount) {
  final formatted = NumberFormat.decimalPattern('fr_FR')
      .format(amount)
      .replaceAll('\u00a0', ' ')
      .replaceAll('\u202f', ' ');
  return '$formatted FCFA';
}

String formatDate(DateTime? date) =>
    date == null ? '' : DateFormat('dd/MM/yyyy').format(date);

/// « il y a 5 min », « hier »… pour les notifications et messages.
String timeAgo(DateTime? date) {
  if (date == null) return '';
  final diff = DateTime.now().difference(date);
  if (diff.inMinutes < 1) return 'À l’instant';
  if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
  if (diff.inHours < 24) return 'Il y a ${diff.inHours} h';
  if (diff.inDays == 1) return 'Hier';
  if (diff.inDays < 7) return 'Il y a ${diff.inDays} jours';
  return formatDate(date);
}

/// Libellé lisible d'un statut technique du backend (EN_ATTENTE -> En attente).
String libelleStatut(String? statut) {
  switch (statut) {
    case null:
    case '':
      return '';
    case 'BROUILLON':
      return 'Brouillon';
    case 'PUBLIE':
      return 'Publié';
    case 'PRESTATAIRE_CHOISI':
      return 'Prestataire choisi';
    case 'TERMINE':
      return 'Terminé';
    case 'RETIRE':
      return 'Retiré';
    case 'A_FAIRE':
      return 'À faire';
    case 'SOUMIS':
      return 'À valider';
    case 'VALIDE':
      return 'Validé';
    case 'REJETE':
      return 'Rejeté';
    case 'APPROUVE':
      return 'Approuvé';
    case 'APPROUVEE':
      return 'Approuvée';
    case 'EN_ATTENTE':
      return 'En attente';
    case 'LITIGE':
      return 'Litige';
    case 'ANNULE':
      return 'Annulé';
    case 'DRAFT':
      return 'En préparation';
    case 'PENDING_PAYMENT':
      return 'Paiement en attente';
    case 'FUNDED':
      return 'Argent déposé';
    case 'PARTIAL_RELEASE':
      return 'Versement partiel';
    case 'COMPLETED':
      return 'Terminé';
    case 'DISPUTED':
      return 'Litige en cours';
    case 'RESOLVED_CLIENT':
    case 'RESOLVED_PROVIDER':
      return 'Litige résolu';
    case 'REFUNDED':
      return 'Remboursé';
    case 'ENVOYE':
      return 'Envoyé';
    case 'VU':
      return 'Vu';
    case 'ACCEPTE_EN_ATTENTE':
      return 'Accepté (en attente du prestataire)';
    case 'CONFIRME':
      return 'Confirmé';
    case 'NON_RETENU':
      return 'Non retenu';
    case 'REMPLACE':
      return 'Remplacé';
    case 'EXPIRE':
      return 'Expiré';
    case 'ENVOYEE':
      return 'Envoyée';
    case 'ACCEPTEE':
      return 'Acceptée';
    case 'REFUSEE':
      return 'Refusée';
    default:
      final lower = statut.replaceAll('_', ' ').toLowerCase();
      return lower[0].toUpperCase() + lower.substring(1);
  }
}
