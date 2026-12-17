class PrestataireFilters {
  const PrestataireFilters({
    this.type,
    this.metier,
    this.zone,
    this.verifie,
    this.noteMin,
    this.disponible,
  });

  final String? type;
  final String? metier;
  final String? zone;
  final bool? verifie;
  final double? noteMin;
  final bool? disponible;

  Map<String, String> toQueryParameters({required int page, int taille = 20}) {
    return {
      if (type != null && type!.isNotEmpty) 'type': type!,
      if (metier != null && metier!.isNotEmpty) 'metier': metier!,
      if (zone != null && zone!.trim().isNotEmpty) 'zone': zone!.trim(),
      if (verifie != null) 'verifie': verifie.toString(),
      if (noteMin != null) 'noteMin': noteMin!.toString(),
      if (disponible != null) 'disponible': disponible.toString(),
      'page': page.toString(),
      'taille': taille.toString(),
    };
  }
}
