import 'prestataire.dart';

class PrestataireDetail {
  const PrestataireDetail({
    required this.carte,
    this.presentation,
    this.tarifJournalierFcfa,
    this.effectif,
    this.vitrine = const [],
    this.avis = const [],
  });

  final Prestataire carte;
  final String? presentation;
  final int? tarifJournalierFcfa;
  final int? effectif;
  final List<dynamic> vitrine;
  final List<dynamic> avis;

  factory PrestataireDetail.fromJson(Map<String, dynamic> json) {
    final carteJson = json['carte'];
    return PrestataireDetail(
      carte: Prestataire.fromJson(
          carteJson is Map<String, dynamic> ? carteJson : json),
      presentation: _stringOrNull(json['presentation']),
      tarifJournalierFcfa: _intOrNull(json['tarifJournalierFcfa']),
      effectif: _intOrNull(json['effectif']),
      vitrine:
          json['vitrine'] is List ? json['vitrine'] as List<dynamic> : const [],
      avis: json['avis'] is List ? json['avis'] as List<dynamic> : const [],
    );
  }

  static String? _stringOrNull(Object? value) =>
      value == null || '$value'.trim().isEmpty ? null : '$value';
  static int? _intOrNull(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value');
}
