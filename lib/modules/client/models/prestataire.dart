class Prestataire {
  const Prestataire({
    required this.id,
    required this.type,
    required this.nom,
    this.metier,
    this.zone,
    this.disponible,
    this.badges = const [],
    this.noteMoyenne,
    this.nombreAvis = 0,
    this.libelleNote,
    this.photoUrl,
    this.peutRecevoirDemande = false,
    this.raisonIndisponible,
  });

  final String id;
  final String type;
  final String nom;
  final String? metier;
  final String? zone;
  final bool? disponible;
  final List<String> badges;
  final double? noteMoyenne;
  final int nombreAvis;
  final String? libelleNote;
  final String? photoUrl;
  final bool peutRecevoirDemande;
  final String? raisonIndisponible;

  factory Prestataire.fromJson(Map<String, dynamic> json) {
    return Prestataire(
      id: _string(json['id']),
      type: _string(json['type']),
      nom: _string(json['nom'], fallback: 'Professionnel'),
      metier: _nullableString(json['metier']),
      zone: _nullableString(json['zone']),
      disponible:
          json['disponible'] is bool ? json['disponible'] as bool : null,
      badges: (json['badges'] as List<dynamic>? ?? [])
          .map((value) => value.toString())
          .toList(),
      noteMoyenne: _doubleOrNull(json['noteMoyenne']),
      nombreAvis: _int(json['nombreAvis']),
      libelleNote: _nullableString(json['libelleNote']),
      photoUrl: _nullableString(json['photoUrl']),
      peutRecevoirDemande: json['peutRecevoirDemande'] == true,
      raisonIndisponible: _nullableString(json['raisonIndisponible']),
    );
  }

  static String _string(Object? value, {String fallback = ''}) =>
      value == null || value.toString().trim().isEmpty
          ? fallback
          : value.toString();
  static String? _nullableString(Object? value) =>
      value == null || value.toString().trim().isEmpty
          ? null
          : value.toString();
  static int _int(Object? value) =>
      value is num ? value.toInt() : int.tryParse('$value') ?? 0;
  static double? _doubleOrNull(Object? value) =>
      value is num ? value.toDouble() : double.tryParse('$value');
}
