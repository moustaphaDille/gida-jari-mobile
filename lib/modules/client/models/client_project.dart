import '../../../core/utils/json_utils.dart';

/// Un jalon (étape) d'un projet — voir `Jalon` côté web.
class ProjectMilestone {
  const ProjectMilestone({
    required this.id,
    required this.label,
    required this.amountFcfa,
    this.order = 0,
    this.status,
    this.clientComment,
    this.proofPhotoUrls,
  });

  final String id;
  final String label;
  final int amountFcfa;
  final int order;
  final String? status; // A_FAIRE, SOUMIS, VALIDE, REJETE, LITIGE, ANNULE
  final String? clientComment;
  final String? proofPhotoUrls;

  bool get isValidated => status == 'VALIDE';
  bool get needsValidation => status == 'SOUMIS';

  factory ProjectMilestone.fromJson(Map<String, dynamic> json) {
    return ProjectMilestone(
      id: jStr(json['id']),
      label: jStr(json['libelle']),
      amountFcfa: jInt(json['montantFcfa']),
      order: jInt(json['ordre']),
      status: json['statut']?.toString(),
      clientComment: json['commentaireClient']?.toString(),
      proofPhotoUrls: json['preuvePhotoUrls']?.toString(),
    );
  }
}

/// Le séquestre (argent déposé) lié à un projet — voir `EscrowTransaction`.
class ProjectEscrow {
  const ProjectEscrow({
    required this.id,
    required this.status,
    required this.totalFcfa,
    required this.releasedFcfa,
    required this.providerName,
    this.providerId,
  });

  final String id;
  final String status;
  final int totalFcfa;
  final int releasedFcfa;
  final String providerName;
  final String? providerId;

  factory ProjectEscrow.fromJson(Map<String, dynamic> json) {
    final beneficiaire = jMap(json['beneficiaire']);
    return ProjectEscrow(
      id: jStr(json['id']),
      status: jStr(json['statut']),
      totalFcfa: jInt(json['montantTotalFcfa']),
      releasedFcfa: jInt(json['montantLibereFcfa']),
      providerName: jPersonName(beneficiaire),
      providerId: beneficiaire?['id']?.toString(),
    );
  }
}

class ClientProject {
  const ClientProject({
    required this.id,
    required this.title,
    required this.description,
    required this.type,
    required this.location,
    required this.budgetFcfa,
    required this.published,
    required this.milestones,
    this.status,
    this.delaiSouhaite,
    this.clientName,
    this.clientId,
    this.photos = const [],
    this.createdAt,
  });

  final String id;
  final String title;
  final String description;
  final String type;
  final String location;
  final int budgetFcfa;
  final bool published;
  final List<ProjectMilestone> milestones;
  final String?
      status; // BROUILLON, PUBLIE, PRESTATAIRE_CHOISI, TERMINE, RETIRE
  final String? delaiSouhaite;
  final String? clientName;
  final String? clientId;
  final List<String> photos;
  final DateTime? createdAt;

  int get validatedCount => milestones.where((m) => m.isValidated).length;
  int get toValidateCount => milestones.where((m) => m.needsValidation).length;
  double get progress =>
      milestones.isEmpty ? 0 : validatedCount / milestones.length;

  factory ClientProject.fromJson(Map<String, dynamic> json) {
    final jalons = jMapList(json['jalons'])
        .map(ProjectMilestone.fromJson)
        .toList()
      ..sort((a, b) => a.order.compareTo(b.order));
    final place = jStr(json['localisation']).isNotEmpty
        ? jStr(json['localisation'])
        : [jStr(json['quartier']), jStr(json['ville'])]
            .where((p) => p.isNotEmpty)
            .join(', ');
    return ClientProject(
      id: jStr(json['id']),
      title: jStr(json['titre']),
      description: jStr(json['description']),
      type: jStr(json['typeProjet']),
      location: place,
      budgetFcfa: jInt(json['budgetEstimeFcfa']),
      published: jBool(json['publie']),
      milestones: jalons,
      status: json['statut']?.toString(),
      delaiSouhaite: json['delaiSouhaite']?.toString(),
      clientName: json['client'] is Map
          ? jPersonName(json['client'])
          : jStr(json['clientResume']),
      clientId: jMap(json['client'])?['id']?.toString(),
      photos: (json['photos'] as List?)?.map((e) => e.toString()).toList() ??
          const <String>[],
      createdAt: jDate(json['createdAt']),
    );
  }
}

/// Projet + son séquestre (null tant qu'aucun prestataire n'est engagé) :
/// c'est exactement le `ProjetVue` du backend / du web.
class ProjectView {
  const ProjectView({required this.project, this.escrow});

  final ClientProject project;
  final ProjectEscrow? escrow;

  factory ProjectView.fromJson(Map<String, dynamic> json) {
    final projectJson = jMap(json['projet']);
    final escrowJson = jMap(json['escrow']);
    return ProjectView(
      // `/api/projets/ouverts` renvoie un projet « nu », sans enveloppe.
      project: ClientProject.fromJson(projectJson ?? json),
      escrow: escrowJson == null ? null : ProjectEscrow.fromJson(escrowJson),
    );
  }
}
