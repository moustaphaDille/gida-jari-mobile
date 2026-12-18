import 'package:flutter/material.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/shared/widgets/app_snackbar.dart';

/// Libellés français des statuts (appels d'offres, candidatures, chantiers).
String statutLibelle(String statut) {
  const libelles = {
    'PUBLIE': 'Publié',
    'BROUILLON': 'Brouillon',
    'EN_DEPOUILLEMENT': 'En dépouillement',
    'ATTRIBUE': 'Attribué',
    'CLOTURE': 'Clôturé',
    'ANNULE': 'Annulé',
    'SOUMISE': 'Envoyée',
    'EN_EVALUATION': 'En évaluation',
    'EN_ATTENTE': 'En attente',
    'APPROUVE': 'Approuvé',
    'APPROUVEE': 'Approuvée',
    'REJETE': 'Rejeté',
    'RETENUE': 'Retenue',
    'REJETEE': 'Non retenue',
    'EN_COURS': 'En cours',
    'TERMINE': 'Terminé',
    'EN_RECLAMATION': 'En réclamation',
  };
  final libelle = libelles[statut];
  if (libelle != null) return libelle;
  if (statut.isEmpty) return '';
  final readable = statut
      .toLowerCase()
      .replaceAll('_', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  if (readable.isEmpty) return '';
  return readable[0].toUpperCase() + readable.substring(1);
}

Color statutCouleur(String statut) {
  switch (statut) {
    case 'PUBLIE':
    case 'EN_COURS':
    case 'RETENUE':
      return AppColors.successGreen;
    case 'EN_EVALUATION':
    case 'EN_DEPOUILLEMENT':
    case 'EN_RECLAMATION':
      return AppColors.warningOrange;
    case 'REJETEE':
    case 'ANNULE':
      return AppColors.errorRed;
    case 'ATTRIBUE':
    case 'SOUMISE':
      return AppColors.primaryBlue;
    default:
      return const Color(0xFF64748B);
  }
}

class PartnerStatCard extends StatelessWidget {
  const PartnerStatCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    this.color = AppColors.primaryBlue,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 2),
          Flexible(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
            ),
          ),
        ],
      ),
    );
  }
}

class PartnerStatusChip extends StatelessWidget {
  const PartnerStatusChip({super.key, required this.statut});

  final String statut;

  @override
  Widget build(BuildContext context) {
    final couleur = statutCouleur(statut);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        statutLibelle(statut),
        style: TextStyle(
            color: couleur, fontSize: 12, fontWeight: FontWeight.w600),
      ),
    );
  }
}

class PartnerEmptyState extends StatelessWidget {
  const PartnerEmptyState(
      {super.key, required this.message, this.icon = Icons.inbox_outlined});

  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: const Color(0xFF94A3B8)),
            const SizedBox(height: 12),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF64748B))),
          ],
        ),
      ),
    );
  }
}

class PartnerErrorBanner extends StatelessWidget {
  const PartnerErrorBanner(
      {super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFDECEA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
              child: Text(message,
                  style: const TextStyle(color: AppColors.errorRed))),
          TextButton(onPressed: onRetry, child: const Text('Réessayer')),
        ],
      ),
    );
  }
}

void afficherMessage(BuildContext context, String texte) {
  AppSnackbar.info(context, texte);
}

void afficherSucces(BuildContext context, String texte) {
  AppSnackbar.success(context, texte);
}

void afficherErreur(BuildContext context, String texte) {
  AppSnackbar.error(context, texte);
}

void afficherAvertissement(BuildContext context, String texte) {
  AppSnackbar.warning(context, texte);
}

/// En-tête de page, comme sur le web : titre + sous-titre + action facultative.
class PartnerPageHeader extends StatelessWidget {
  const PartnerPageHeader(
      {super.key, required this.titre, required this.sousTitre, this.action});

  final String titre;
  final String sousTitre;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titre,
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary)),
          const SizedBox(height: 4),
          Text(sousTitre,
              style: const TextStyle(fontSize: 14, color: Color(0xFF64748B))),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ],
      ),
    );
  }
}

/// Carte blanche à bordure fine, identique aux cartes du web.
class PartnerCard extends StatelessWidget {
  const PartnerCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: child,
    );
  }
}

/// Titre de section (« Mes candidatures », « Mes chantiers »…).
class PartnerSectionTitle extends StatelessWidget {
  const PartnerSectionTitle(this.texte, {super.key});

  final String texte;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
      child: Text(texte,
          style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary)),
    );
  }
}

/// Pastille d'information (institution, date, effectif…), comme les « chips » du web.
class PartnerChip extends StatelessWidget {
  const PartnerChip({super.key, required this.icone, required this.texte});

  final IconData icone;
  final String texte;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
          color: const Color(0xFFF1F4F9),
          borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icone, size: 14, color: const Color(0xFF64748B)),
          const SizedBox(width: 6),
          Flexible(
              child: Text(texte,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textPrimary))),
        ],
      ),
    );
  }
}

/// Date au format français (dd/mm/yyyy) à partir de la date API (yyyy-mm-dd).
String dateFr(String iso) {
  final parts = iso.split('-');
  if (parts.length != 3) return iso;
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}
