import 'prestataire.dart';

class PrestatairePage {
  const PrestatairePage({
    required this.elements,
    required this.page,
    required this.taille,
    required this.total,
    required this.voirPlus,
  });

  final List<Prestataire> elements;
  final int page;
  final int taille;
  final int total;
  final bool voirPlus;

  factory PrestatairePage.fromJson(Map<String, dynamic> json) {
    final rawElements = json['elements'];
    return PrestatairePage(
      elements: rawElements is List
          ? rawElements
              .whereType<Map<String, dynamic>>()
              .map(Prestataire.fromJson)
              .toList()
          : const [],
      page: _int(json['page']),
      taille: _int(json['taille']),
      total: _int(json['total']),
      voirPlus: json['voirPlus'] == true,
    );
  }

  static int _int(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;
}
