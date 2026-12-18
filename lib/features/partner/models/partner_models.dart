// Modèles des profils partenaires (BTP, ONG, fournisseur).
// Les champs suivent les réponses réelles du backend Gida Jari.

String _s(Object? v) => v?.toString() ?? '';

int _i(Object? v) {
  if (v is num) return v.toInt();
  return int.tryParse(_s(v)) ?? 0;
}

class AppelOffre {
  const AppelOffre({
    required this.id,
    required this.titre,
    required this.cahier,
    required this.dateLimite,
    required this.statut,
    required this.institution,
  });

  final String id;
  final String titre;
  final String cahier;
  final String dateLimite;
  final String statut;
  final String institution;

  factory AppelOffre.fromJson(Map<String, dynamic> j) {
    final inst = j['institution'];
    return AppelOffre(
      id: _s(j['id']),
      titre: _s(j['titre']),
      cahier: _s(j['cahierDesChargesTexte']),
      dateLimite: _s(j['dateLimiteDepot']),
      statut: _s(j['statut']),
      institution: inst is Map ? _s(inst['nom']) : '',
    );
  }
}

class Candidature {
  const Candidature({
    required this.id,
    this.candidatId = '',
    required this.appelId,
    required this.appelTitre,
    required this.candidat,
    required this.montant,
    required this.proposition,
    required this.statut,
  });

  final String id;
  final String candidatId;
  final String appelId;
  final String appelTitre;
  final String candidat;
  final int montant;
  final String proposition;
  final String statut;

  factory Candidature.fromJson(Map<String, dynamic> j) {
    final appel = j['appelOffre'];
    final cand = j['candidat'] is Map
        ? j['candidat']
        : j['entrepriseCandidate'] is Map
            ? j['entrepriseCandidate']
            : j['entreprise'];
    String candidatName = '';
    if (cand is Map) {
      final entreprise = cand['entreprise'];
      final map = entreprise is Map
          ? Map<String, dynamic>.from(entreprise)
          : Map<String, dynamic>.from(cand);
      candidatName = _s(map['raisonSociale']).trim();
      if (candidatName.isEmpty) {
        candidatName = _s(map['nomEntreprise']).trim();
      }
      if (candidatName.isEmpty) {
        candidatName = _s(map['nomAffiche']).trim();
      }
      if (candidatName.isEmpty) {
        candidatName = [_s(map['prenom']), _s(map['nom'])]
            .where((part) => part.trim().isNotEmpty)
            .join(' ')
            .trim();
      }
      if (candidatName.isEmpty) {
        candidatName = _s(map['nom']).trim();
      }
    }
    return Candidature(
      id: _s(j['id']),
      candidatId: cand is Map ? _s(cand['id']) : '',
      appelId: appel is Map ? _s(appel['id']) : '',
      appelTitre: appel is Map ? _s(appel['titre']) : '',
      candidat: candidatName,
      montant: _i(j['montantPropositionFcfa']),
      proposition: _s(j['propositionTechnique']),
      statut: _s(j['statut']),
    );
  }
}

class ChantierResume {
  const ChantierResume({
    required this.id,
    required this.projetTitre,
    required this.lieu,
    required this.statut,
    required this.montantTotal,
    required this.etapesTotal,
    required this.etapesValidees,
  });

  final String id;
  final String projetTitre;
  final String lieu;
  final String statut;
  final int montantTotal;
  final int etapesTotal;
  final int etapesValidees;

  factory ChantierResume.fromJson(Map<String, dynamic> j) {
    final etapes = (j['etapes'] as List?) ?? const [];
    final validees = etapes
        .whereType<Map>()
        .where((e) => e['statut'] == 'VALIDEE' || e['statut'] == 'VERSEE')
        .length;
    return ChantierResume(
      id: _s(j['id']),
      projetTitre: _s(j['projetTitre']),
      lieu: _s(j['lieu']),
      statut: _s(j['statut']),
      montantTotal: _i(j['montantTotalFcfa']),
      etapesTotal: etapes.length,
      etapesValidees: validees,
    );
  }
}

class ProduitCatalogue {
  const ProduitCatalogue({
    this.id = '',
    required this.nom,
    required this.categorie,
    required this.unite,
    required this.prix,
    required this.stock,
    required this.actif,
  });

  final String id;
  final String nom;
  final String categorie;
  final String unite;
  final int prix;
  final int stock;
  final bool actif;

  factory ProduitCatalogue.fromJson(Map<String, dynamic> j) {
    return ProduitCatalogue(
      id: _s(j['id']),
      nom: _s(j['nom']),
      categorie: _s(j['categorie']),
      unite: _s(j['unite']),
      prix: _i(j['prixUnitaireFcfa']),
      stock: _i(j['stockDisponible']),
      actif: j['actif'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'nom': nom,
        'categorie': categorie,
        'unite': unite,
        'prixUnitaireFcfa': prix,
        'stockDisponible': stock,
        'actif': actif,
      };
}
