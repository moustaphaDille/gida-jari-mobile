import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/features/auth/providers/auth_providers.dart';
import 'package:gida_jari_mobile/features/profile/providers/profile_provider.dart';
import 'package:gida_jari_mobile/shared/models/user_profile.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_actions.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/features/partner/services/partner_services.dart';
import 'package:gida_jari_mobile/modules/partner/kyc/kyc_screen.dart';
import 'package:gida_jari_mobile/modules/partner/portfolio/portfolio_screen.dart';

/// Un champ du formulaire de profil, défini comme dans le web (ChampProfil).
class _Champ {
  const _Champ(this.cle, this.libelle,
      {this.requis = false,
      this.nombre = false,
      this.options,
      this.aide,
      this.image = false});

  final String cle;
  final String libelle;
  final bool requis;
  final bool nombre;
  final List<String>? options;
  final String? aide;
  final bool image;
}

/// Champs par profil : identiques à ceux du web (modules/*/pages/profil.component.ts).
List<_Champ> champsPour(ProfileType type) {
  switch (type) {
    case ProfileType.entrepriseBtp:
      return const [
        _Champ('nomCommercial', 'Nom commercial', requis: true),
        _Champ('nif', 'NIF', requis: true),
        _Champ('rccm', 'RCCM', requis: true),
        _Champ('domaineActivite', 'Domaine d’activité'),
        _Champ('effectif', 'Effectif', nombre: true),
      ];
    case ProfileType.ongInstitution:
      return const [
        _Champ('raisonSociale', 'Raison sociale', requis: true),
        _Champ('nifOuRccm', 'NIF / RCCM', requis: true),
        _Champ('typeOrganisation', 'Type d’organisation', options: [
          'ONG',
          'Institution publique',
          'Collectivité',
          'Bailleur',
          'Association'
        ]),
        _Champ('statutLegal', 'Statut légal'),
        _Champ('oddCible', 'ODD ciblé',
            aide: 'Ex : ODD 6 - Eau propre et assainissement'),
        _Champ('logoUrl', 'Logo', image: true),
      ];
    case ProfileType.fournisseurMateriaux:
      return const [
        _Champ('nomBoutique', 'Nom de la boutique', requis: true),
        _Champ('nif', 'NIF'),
        _Champ('categories', 'Catégories vendues',
            aide: 'Séparées par des virgules : ciment, fer, bois...'),
        _Champ('zonesLivraison', 'Zones de livraison',
            aide: 'Ex : Niamey, Kollo, Dosso'),
        _Champ('fraisLivraisonFcfa', 'Frais de livraison (FCFA)', nombre: true),
      ];
    default:
      return const [];
  }
}

List<_Champ> champsCommunsPour(ProfileType type) {
  if (type != ProfileType.entrepriseBtp &&
      type != ProfileType.fournisseurMateriaux) {
    return const [];
  }
  return const [
    _Champ('ville', 'Ville'),
    _Champ('quartier', 'Quartier'),
    _Champ('paysResidence', 'Pays de résidence'),
    _Champ('photoUrl', 'Photo de profil', image: true),
  ];
}

/// « Mon profil » : même contenu que la page web du profil partenaire.
class PartnerProfilePage extends ConsumerStatefulWidget {
  const PartnerProfilePage({super.key, required this.profileType});

  final ProfileType profileType;

  @override
  ConsumerState<PartnerProfilePage> createState() => _PartnerProfilePageState();
}

class _PartnerProfilePageState extends ConsumerState<PartnerProfilePage> {
  bool _loading = true;
  bool _saving = false;
  String? _error;
  String _kycLevel = '';
  final Map<String, TextEditingController> _ctrl = {};
  final Map<String, String> _initialValues = {};

  @override
  void initState() {
    super.initState();
    for (final c in [
      ...champsPour(widget.profileType),
      ...champsCommunsPour(widget.profileType),
    ]) {
      _ctrl[c.cle] = TextEditingController();
    }
    _charger();
  }

  @override
  void dispose() {
    for (final c in _ctrl.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final userId = await ref.read(tokenStorageProvider).readUserId() ?? '';
      final data = await ref
          .read(profileServiceProvider)
          .getProfile(userId: userId, profileType: widget.profileType);
      _initialValues.clear();
      for (final entry in _ctrl.entries) {
        final v = data.values[entry.key];
        final value = v == null ? '' : '$v';
        entry.value.text = value;
        _initialValues[entry.key] = value;
      }
      if (!mounted) return;
      setState(() {
        _kycLevel = '${data.values['kycLevel'] ?? ''}';
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorMessage(e);
        _loading = false;
      });
    }
  }

  int get _niveauKyc {
    final m = RegExp(r'NIVEAU_(\d)').firstMatch(_kycLevel);
    return m == null ? 0 : int.parse(m.group(1)!);
  }

  Future<void> _enregistrer() async {
    final champs = champsPour(widget.profileType);
    final champsCommuns = champsCommunsPour(widget.profileType);
    final manquants = champs
        .where((c) => c.requis && _ctrl[c.cle]!.text.trim().isEmpty)
        .toList();
    if (manquants.isNotEmpty) {
      afficherAvertissement(context,
          'Champs obligatoires : ${manquants.map((c) => c.libelle).join(', ')}.');
      return;
    }
    final body = <String, dynamic>{};
    final commonBody = <String, dynamic>{};
    for (final c in champs) {
      final t = _ctrl[c.cle]!.text.trim();
      if (t.isEmpty && t == (_initialValues[c.cle] ?? '')) continue;
      if (c.nombre) {
        if (t.isEmpty) continue;
        final number = int.tryParse(t);
        if (number == null) {
          afficherAvertissement(
              context, 'Valeur numérique invalide : ${c.libelle}.');
          return;
        }
        body[c.cle] = number;
      } else {
        body[c.cle] = t;
      }
    }
    for (final c in champsCommuns) {
      final value = _ctrl[c.cle]!.text.trim();
      if (value.isNotEmpty || value != (_initialValues[c.cle] ?? '')) {
        commonBody[c.cle] = value;
      }
    }
    if (body.isEmpty && commonBody.isEmpty) {
      afficherAvertissement(context, 'Aucune modification à enregistrer.');
      return;
    }
    setState(() => _saving = true);
    try {
      await ref.read(profileServiceProvider).updateProfile(
            profileType: widget.profileType,
            profileFields: body,
            commonFields: commonBody,
          );
      if (!mounted) return;
      await _charger();
      if (!mounted) return;
      setState(() => _saving = false);
      if (_error == null) {
        afficherSucces(context, 'Profil enregistré.');
      } else {
        afficherErreur(context, _error!);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      afficherErreur(context, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());
    final champs = champsPour(widget.profileType);
    final champsCommuns = champsCommunsPour(widget.profileType);
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const PartnerPageHeader(
            titre: 'Mon profil',
            sousTitre:
                'Les champs marqués * servent à vérifier votre identité et à débloquer la publication ainsi que la mise en relation.',
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: PartnerErrorBanner(message: _error!, onRetry: _charger),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: PartnerCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final c in champs) ...[
                    _champ(c),
                    const SizedBox(height: 12),
                  ],
                  if (champsCommuns.isNotEmpty) ...[
                    const Divider(height: 24),
                    const Text(
                      'Informations communes',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    for (final c in champsCommuns) ...[
                      _champ(c),
                      const SizedBox(height: 12),
                    ],
                  ],
                  FilledButton.icon(
                    onPressed: _saving ? null : _enregistrer,
                    icon: const Icon(Icons.check, size: 18),
                    label: Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: PartnerCard(child: _carteKyc()),
          ),
        ],
      ),
    );
  }

  Widget _champ(_Champ c) {
    if (c.image) return _champImage(c);
    final label = RichText(
      text: TextSpan(
        style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary),
        children: [
          TextSpan(text: c.libelle),
          if (c.requis)
            const TextSpan(
                text: ' *', style: TextStyle(color: AppColors.errorRed)),
        ],
      ),
    );
    final ctrl = _ctrl[c.cle]!;
    final Widget field;
    if (c.options != null) {
      final valeur = c.options!.contains(ctrl.text) ? ctrl.text : null;
      field = DropdownButtonFormField<String>(
        initialValue: valeur,
        isExpanded: true,
        decoration: const InputDecoration(border: OutlineInputBorder()),
        items: [
          for (final o in c.options!)
            DropdownMenuItem(
              value: o,
              child: Text(o, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: (v) => setState(() => ctrl.text = v ?? ''),
      );
    } else {
      field = TextField(
        controller: ctrl,
        keyboardType: c.nombre ? TextInputType.number : TextInputType.text,
        decoration: const InputDecoration(border: OutlineInputBorder()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        label,
        const SizedBox(height: 6),
        field,
        if (c.aide != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(c.aide!,
                style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
          ),
      ],
    );
  }

  /// Logo : aperçu et téléversement (comme le champ Logo du web).
  Widget _champImage(_Champ c) {
    final ctrl = _ctrl[c.cle]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(c.libelle,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        const SizedBox(height: 6),
        if (ctrl.text.isNotEmpty)
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.network(urlComplete(ctrl.text),
                height: 96,
                width: 96,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    const Icon(Icons.image_outlined, size: 48)),
          ),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          onPressed: () async {
            final chemin = await choisirPhoto();
            if (chemin == null) return;
            try {
              final url =
                  await ref.read(fichierServiceProvider).televerser(chemin);
              if (!mounted) return;
              setState(() => ctrl.text = url);
            } catch (e) {
              if (mounted) afficherErreur(context, errorMessage(e));
            }
          },
          icon: const Icon(Icons.image_outlined, size: 18),
          label: Text(
            ctrl.text.isEmpty
                ? (c.cle == 'photoUrl'
                    ? 'Ajouter une photo'
                    : 'Choisir le logo')
                : (c.cle == 'photoUrl'
                    ? 'Changer la photo'
                    : 'Changer le logo'),
          ),
        ),
        if (c.cle == 'photoUrl' && ctrl.text.isNotEmpty)
          TextButton(
            onPressed: () => setState(ctrl.clear),
            child: const Text('Retirer la photo'),
          ),
      ],
    );
  }

  Widget _carteKyc() {
    final niveau = _niveauKyc;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.verified_user_outlined,
                color: AppColors.primaryBlue),
            const SizedBox(width: 8),
            const Expanded(
              child: Text(
                'Niveau de vérification',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
              ),
            ),
          ],
        ),
        if (_kycLevel.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: PartnerChip(
                icone: Icons.badge_outlined, texte: 'Niveau $niveau'),
          ),
        const SizedBox(height: 12),
        Row(
          children: List.generate(
            6,
            (i) => Expanded(
              child: Container(
                height: 8,
                margin: EdgeInsets.only(right: i == 5 ? 0 : 6),
                decoration: BoxDecoration(
                  color: i < niveau
                      ? AppColors.successGreen
                      : const Color(0xFFE8EDF5),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text('$niveau / 6',
            style: const TextStyle(fontSize: 12, color: Color(0xFF64748B))),
        const SizedBox(height: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const KycPage())),
              icon: const Icon(Icons.verified_user_outlined, size: 18),
              label: const Text('Vérifier mes documents'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PortfolioPage())),
              icon: const Icon(Icons.photo_library_outlined, size: 18),
              label: const Text('Portfolio'),
            ),
          ],
        ),
      ],
    );
  }
}
