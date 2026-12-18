import 'dart:convert';

import 'package:gida_jari_mobile/core/network/api_client.dart';
import 'package:gida_jari_mobile/core/network/api_endpoints.dart';
import 'package:gida_jari_mobile/features/partner/models/partner_models.dart';

/// Entreprise BTP : appels d'offres, candidatures, devis, chantiers, annuaire, preuves.
class BtpService {
  BtpService(this._api);
  final ApiClient _api;

  // --- Appels d'offres ---
  Future<List<AppelOffre>> appelsOffres() async {
    final items =
        await _api.getList('/api/entreprises-btp/appels-offres', auth: true);
    return items
        .whereType<Map<String, dynamic>>()
        .map(AppelOffre.fromJson)
        .toList();
  }

  Future<List<Candidature>> mesCandidatures() async {
    final items =
        await _api.getList('/api/entreprises-btp/candidatures', auth: true);
    return items
        .whereType<Map<String, dynamic>>()
        .map(Candidature.fromJson)
        .toList();
  }

  Future<void> candidater(
      {required String appelId,
      required String proposition,
      required int montant}) async {
    await _api.post(
      '/api/entreprises-btp/appels-offres/$appelId/candidatures',
      auth: true,
      body: {
        'propositionTechnique': proposition,
        'montantPropositionFcfa': montant
      },
    );
  }

  // --- Devis ---
  Future<List<Map<String, dynamic>>> mesDevis() async {
    final items = await _api.getList('/api/devis/mes-devis', auth: true);
    return items.whereType<Map<String, dynamic>>().toList();
  }

  /// Projets publiés sans prestataire, pour choisir le projet d'un devis.
  Future<List<Map<String, dynamic>>> projetsOuverts() async {
    final items = await _api.getList('/api/projets/ouverts', auth: true);
    return items.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> envoyerDevis(Map<String, dynamic> corps) async {
    await _api.post('/api/devis', auth: true, body: corps);
  }

  Future<void> retirerDevis(String id) async {
    await _api.post('/api/devis/$id/retirer', auth: true, body: {});
  }

  Future<void> confirmerDevis(String id) async {
    await _api.post('/api/devis/$id/confirmer', auth: true, body: {});
  }

  Future<void> refuserAcceptationDevis(String id) async {
    await _api.post('/api/devis/$id/refuser-acceptation', auth: true, body: {});
  }

  // --- Chantiers ---
  Future<List<ChantierResume>> chantiers() async {
    final items = await _api.getList('/api/chantiers', auth: true);
    return items
        .whereType<Map<String, dynamic>>()
        .map(ChantierResume.fromJson)
        .toList();
  }

  Future<Map<String, dynamic>> chantierDetail(String id) =>
      _api.get('/api/chantiers/$id', auth: true);

  /// Preuve d'une étape : photo obligatoire, position facultative (RG-25).
  Future<void> preuveEtape({
    required String jalonId,
    required String photoUrl,
    double? latitude,
    double? longitude,
  }) async {
    await _api.post(
      '/api/missions/jalons/preuve',
      auth: true,
      body: {
        'jalonId': jalonId,
        'photoUrl': photoUrl,
        'latitude': latitude,
        'longitude': longitude
      },
    );
  }

  // --- Annuaire ---
  /// Professionnels (ARTISAN, ENTREPRISE_BTP, INGENIEUR_ARCHITECTE).
  Future<List<Map<String, dynamic>>> professionnels({String? type}) async {
    final q = (type == null || type.isEmpty) ? '' : '?type=$type';
    final page = await _api.get('/api/prestataires$q', auth: true);
    final elements = (page['elements'] as List?) ?? const [];
    return elements.whereType<Map<String, dynamic>>().toList();
  }

  Future<Map<String, dynamic>> fichePrestataire(String id) =>
      _api.get('/api/prestataires/$id', auth: true);

  /// Matériaux disponibles chez les fournisseurs.
  Future<List<Map<String, dynamic>>> materiaux({String? q}) async {
    final suffixe =
        (q == null || q.isEmpty) ? '' : '?q=${Uri.encodeQueryComponent(q)}';
    final page = await _api.get('/api/materiaux$suffixe', auth: true);
    final elements = (page['elements'] as List?) ?? const [];
    return elements.whereType<Map<String, dynamic>>().toList();
  }

  /// Demande de prix : le backend ouvre une conversation avec le fournisseur.
  Future<Map<String, dynamic>> demandePrix(
          String produitId, Map<String, dynamic> corps) =>
      _api.post('/api/materiaux/produits/$produitId/demande-prix',
          auth: true, body: corps);
}

/// ONG institution : publication des appels d'offres, candidatures et attribution.
class OngService {
  OngService(this._api);
  final ApiClient _api;

  Future<List<AppelOffre>> appelsOffres() async {
    final items =
        await _api.getList('/api/ong-institutions/appels-offres', auth: true);
    return items
        .whereType<Map<String, dynamic>>()
        .map(AppelOffre.fromJson)
        .toList();
  }

  Future<void> publier(
      {required String titre,
      required String cahier,
      required String dateLimite}) async {
    await _api.post(
      '/api/ong-institutions/appels-offres',
      auth: true,
      body: {
        'titre': titre,
        'cahierDesChargesTexte': cahier,
        'dateLimiteDepot': dateLimite
      },
    );
  }

  Future<void> cloturer(String appelId) async {
    await _api.patch('/api/ong-institutions/appels-offres/$appelId/cloturer',
        auth: true);
  }

  Future<List<Candidature>> candidatures(String appelId) async {
    final items = await _api.getList(
        '/api/ong-institutions/appels-offres/$appelId/candidatures',
        auth: true);
    final liste = items
        .whereType<Map<String, dynamic>>()
        .map(Candidature.fromJson)
        .toList();
    liste.sort((a, b) => a.montant.compareTo(b.montant));
    return liste;
  }

  /// Décision : le statut est passé en paramètre d'URL (RETENUE, REJETEE, EN_EVALUATION).
  Future<void> statuer(String candidatureId, String statut) async {
    await _api.patch(
        '/api/ong-institutions/candidatures/$candidatureId/statut?statut=$statut',
        auth: true);
  }
}

/// Fournisseur de matériaux : catalogue.
class FournisseurService {
  FournisseurService(this._api);
  final ApiClient _api;

  Future<List<ProduitCatalogue>> catalogue(String fournisseurId) async {
    final items = await _api
        .getList('/api/fournisseurs/$fournisseurId/catalogue', auth: true);
    return items
        .whereType<Map<String, dynamic>>()
        .map(ProduitCatalogue.fromJson)
        .toList();
  }

  Future<void> ajouter(ProduitCatalogue produit) async {
    await _api.post('/api/fournisseurs/catalogue',
        auth: true, body: produit.toJson());
  }

  Future<void> modifier(String produitId, ProduitCatalogue produit) async {
    await _api.put('/api/fournisseurs/catalogue/$produitId',
        auth: true, body: produit.toJson());
  }

  Future<void> supprimer(String produitId) async {
    await _api.delete('/api/fournisseurs/catalogue/$produitId', auth: true);
  }
}

/// Messagerie : conversations et messages (comme le web).
class MessagerieService {
  MessagerieService(this._api);
  final ApiClient _api;

  Future<List<Map<String, dynamic>>> conversations() async {
    final items =
        await _api.getList('/api/messagerie/conversations', auth: true);
    return items.whereType<Map<String, dynamic>>().toList();
  }

  Future<List<Map<String, dynamic>>> messages(String conversationId) async {
    final items = await _api.getList(
        '/api/messagerie/conversations/$conversationId/messages',
        auth: true);
    return items.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> envoyer(String conversationId, String contenu) async {
    await _api.post('/api/messagerie/conversations/$conversationId/messages',
        auth: true, body: {'contenu': contenu});
  }

  /// Ouvre (ou retrouve) une conversation avec un destinataire.
  Future<Map<String, dynamic>> ouvrir(
      {required String destinataireId, String? projetId}) {
    return _api.post('/api/messagerie/conversations', auth: true, body: {
      'destinataireId': destinataireId,
      if (projetId != null) 'projetId': projetId
    });
  }
}

/// KYC : soumission de documents et historique.
class KycService {
  KycService(this._api);
  final ApiClient _api;

  Future<List<Map<String, dynamic>>> mesSoumissions() async {
    final items = await _api.getList('/api/kyc/mes-soumissions', auth: true);
    return items.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> soumettre(
      {required String niveauVise,
      required String typeDocument,
      required String documentUrl}) async {
    await _api.post('/api/kyc/soumissions', auth: true, body: {
      'niveauVise': niveauVise,
      'typeDocument': typeDocument,
      'documentUrl': documentUrl
    });
  }
}

/// Portfolio : réalisations photographiées.
class PortfolioService {
  PortfolioService(this._api);
  final ApiClient _api;

  Future<List<Map<String, dynamic>>> monPortfolio() async {
    final items = await _api.getList('/api/portfolio', auth: true);
    return items.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> ajouter(
      {required String titre,
      required String description,
      required String photoUrl}) async {
    await _api.post('/api/portfolio', auth: true, body: {
      'titre': titre,
      'description': description,
      'photoUrl': photoUrl
    });
  }

  Future<void> supprimer(String id) async {
    await _api.delete('/api/portfolio/$id', auth: true);
  }
}

/// Téléversement de fichiers (photos, documents, logo).
class FichierService {
  FichierService(this._api);
  final ApiClient _api;

  /// Renvoie l'URL relative du fichier envoyé (ex. /files/...).
  Future<String> televerser(String cheminLocal) async {
    final json = await _api.uploadFile('/api/files', filePath: cheminLocal);
    return '${json['url'] ?? ''}';
  }
}

/// Pour l'affichage : transforme une URL relative du serveur en URL complète.
String urlComplete(String? url) {
  if (url == null || url.isEmpty) return '';
  if (url.startsWith('http')) return url;
  return '${ApiEndpoints.baseUrl}$url';
}

/// Décode un JSON éventuel (utilisé pour certains champs texte du backend).
Object? decoder(String s) => jsonDecode(s);
