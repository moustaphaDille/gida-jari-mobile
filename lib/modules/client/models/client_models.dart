import '../../../core/utils/json_utils.dart';

/// Infos du compte connecté (`GET /api/compte/moi`) — même source que le web.
class Compte {
  const Compte({
    required this.id,
    required this.profileType,
    required this.name,
    required this.phone,
    required this.email,
    required this.kycLevel,
    required this.walletBalance,
    required this.profileScore,
    required this.unreadNotifications,
    required this.unreadMessages,
    required this.badges,
  });

  final String id;
  final String profileType;
  final String name;
  final String phone;
  final String email;
  final String kycLevel;
  final int walletBalance;
  final double profileScore; // 0..100
  final int unreadNotifications;
  final int unreadMessages;
  final List<String> badges;

  /// Prénom (ou premier mot du nom) pour « Bonjour, … ».
  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty ? '' : parts.first;
  }

  factory Compte.fromJson(Map<String, dynamic> json) {
    final extractedScore = jProfileScore(json);
    final fallbackFields = [
      json['nom'],
      json['phone'],
      json['email'],
      json['kycLevel'],
    ];
    final fallbackFilled = fallbackFields
        .where((value) => value != null && value.toString().trim().isNotEmpty)
        .length;
    final profileScore =
        extractedScore > 0 ? extractedScore : fallbackFilled * 25.0;
    return Compte(
      id: jStr(json['id']),
      profileType: jStr(json['profileType']),
      name: jStr(json['nom']),
      phone: jStr(json['phone']),
      email: jStr(json['email']),
      kycLevel: jStr(json['kycLevel']),
      walletBalance: jInt(json['walletBalance']),
      profileScore: profileScore,
      unreadNotifications: jInt(json['notificationsNonLues']),
      unreadMessages: jInt(json['messagesNonLus']),
      badges: (json['badges'] as List?)?.map((e) => e.toString()).toList() ??
          <String>[],
    );
  }
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.title,
    required this.content,
    required this.read,
    this.link,
    this.createdAt,
  });

  final String id;
  final String title;
  final String content;
  final bool read;
  final String? link;
  final DateTime? createdAt;

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    return AppNotification(
      id: jStr(json['id']),
      title: jStr(json['titre']),
      content: jStr(json['contenu']),
      read: jBool(json['lu']),
      link: json['lien']?.toString(),
      createdAt: jDate(json['createdAt']),
    );
  }
}

class QuoteStep {
  const QuoteStep({required this.label, required this.amountFcfa, this.days});

  final String label;
  final int amountFcfa;
  final int? days;

  factory QuoteStep.fromJson(Map<String, dynamic> json) => QuoteStep(
        label: jStr(json['libelle']),
        amountFcfa: jInt(json['montantFcfa']),
        days: json['dureeJours'] == null ? null : jInt(json['dureeJours']),
      );
}

/// Un devis reçu par le client (`DevisVue` du backend).
class QuoteView {
  const QuoteView({
    required this.id,
    required this.status,
    required this.totalFcfa,
    required this.providerName,
    required this.steps,
    this.delay,
    this.message,
    this.providerId,
    this.rating,
    this.ratingCount = 0,
    this.commissionFcfa = 0,
    this.conversationId,
  });

  final String id;
  final String status;
  final int totalFcfa;
  final String providerName;
  final String? providerId;
  final String? delay;
  final String? message;
  final double? rating;
  final int ratingCount;
  final int commissionFcfa;
  final String? conversationId;
  final List<QuoteStep> steps;

  /// Le client peut encore accepter / refuser ce devis.
  bool get canDecide => status == 'ENVOYE' || status == 'VU';

  factory QuoteView.fromJson(Map<String, dynamic> json) {
    final devis = jMap(json['devis']) ?? json;
    final prestataire = jMap(json['prestataire']);
    return QuoteView(
      id: jStr(devis['id']),
      status: jStr(devis['statut']),
      totalFcfa: jInt(devis['montantTotalFcfa']),
      providerName: jStr(prestataire?['nom']),
      providerId: prestataire?['id']?.toString(),
      delay: devis['delai']?.toString(),
      message: devis['message']?.toString(),
      rating: json['noteMoyenne'] == null ? null : jDouble(json['noteMoyenne']),
      ratingCount: jInt(json['nombreAvis']),
      commissionFcfa: jInt(json['commissionFcfa']),
      conversationId: json['conversationId']?.toString(),
      steps: jMapList(devis['etapes']).map(QuoteStep.fromJson).toList(),
    );
  }
}

/// Proposition d'études envoyée par un architecte / ingénieur au client.
class StudyProposal {
  const StudyProposal({
    required this.id,
    required this.title,
    required this.description,
    required this.totalFcfa,
    required this.status,
    required this.projectTitle,
    required this.expertName,
    required this.phases,
  });

  final String id;
  final String title;
  final String description;
  final int totalFcfa;
  final String status; // BROUILLON, ENVOYEE, ACCEPTEE, REFUSEE
  final String projectTitle;
  final String expertName;
  final List<QuoteStep> phases;

  bool get canDecide => status == 'ENVOYEE';

  factory StudyProposal.fromJson(Map<String, dynamic> json) => StudyProposal(
        id: jStr(json['id']),
        title: jStr(json['titre']),
        description: jStr(json['description']),
        totalFcfa: jInt(json['montantTotalFcfa']),
        status: jStr(json['statut']),
        projectTitle: jStr(jMap(json['projet'])?['titre']),
        expertName: jPersonName(json['expert']),
        phases: jMapList(json['phases']).map(QuoteStep.fromJson).toList(),
      );
}
