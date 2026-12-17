import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/features/profile/providers/profile_provider.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/shared/models/user_profile.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_actions.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';

/// Vérification KYC : soumettre un document et suivre les décisions (comme le web).
class KycPage extends ConsumerStatefulWidget {
  const KycPage({super.key});

  @override
  ConsumerState<KycPage> createState() => _KycPageState();
}

class _KycPageState extends ConsumerState<KycPage> {
  static const _niveauxCommun = {
    'NIVEAU_3_PIECE_IDENTITE': 'Pièce d’identité',
    'NIVEAU_4_JUSTIFICATIF_DOMICILE': 'Justificatif de domicile',
  };
  static const _niveauxProfessionnels = {
    'NIVEAU_5_DOCUMENTS_PROFESSIONNELS': 'Documents professionnels',
    'NIVEAU_6_VERIFICATION_TERRAIN': 'Vérification terrain',
  };

  Map<String, String> get _niveaux {
    final profile = ref.watch(currentProfileProvider).value?.profileType;
    if (profile == ProfileType.artisan ||
        profile == ProfileType.architecteIngenieur) {
      return {..._niveauxCommun, ..._niveauxProfessionnels};
    }
    return _niveauxCommun;
  }

  final _typeDoc = TextEditingController();
  String _niveau = 'NIVEAU_3_PIECE_IDENTITE';
  String _documentUrl = '';
  bool _loading = true;
  bool _envoi = false;
  String? _error;
  List<Map<String, dynamic>> _historique = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _typeDoc.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final liste = await ref.read(kycServiceProvider).mesSoumissions();
      if (!mounted) return;
      setState(() {
        _historique = liste;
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

  Future<void> _choisirDocument() async {
    final chemin = await choisirDocumentKyc();
    if (chemin == null) return;
    try {
      final url = await ref.read(fichierServiceProvider).televerser(chemin);
      if (!mounted) return;
      setState(() => _documentUrl = url);
      afficherSucces(context, 'Document téléversé.');
    } catch (e) {
      if (mounted) afficherErreur(context, errorMessage(e));
    }
  }

  Future<void> _soumettre() async {
    if (_typeDoc.text.trim().isEmpty || _documentUrl.isEmpty) {
      afficherAvertissement(
          context, 'Indiquez le type de document et ajoutez le fichier.');
      return;
    }
    setState(() => _envoi = true);
    try {
      await ref.read(kycServiceProvider).soumettre(
            niveauVise: _niveau,
            typeDocument: _typeDoc.text.trim(),
            documentUrl: _documentUrl,
          );
      if (!mounted) return;
      _typeDoc.clear();
      setState(() {
        _documentUrl = '';
        _envoi = false;
      });
      afficherSucces(context, 'Document envoyé pour vérification.');
      _charger();
    } catch (e) {
      if (!mounted) return;
      setState(() => _envoi = false);
      afficherErreur(context, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
          title: const Text('Vérifier mes documents'),
          backgroundColor: Colors.white,
          elevation: 0),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const PartnerPageHeader(
              titre: 'Vérification de vos documents',
              sousTitre:
                  'Confirmez votre identité ou votre activité pour renforcer la confiance et accéder à davantage de missions.',
            ),
            PartnerCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: _niveau,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Niveau de vérification souhaité',
                      helperText:
                          'Choisissez le type de justificatif à faire vérifier.',
                    ),
                    items: [
                      for (final e in _niveaux.entries)
                        DropdownMenuItem(
                          value: e.key,
                          child: Text(e.value,
                              maxLines: 1, overflow: TextOverflow.ellipsis),
                        ),
                    ],
                    onChanged: (v) => setState(() => _niveau = v ?? _niveau),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _typeDoc,
                    decoration: const InputDecoration(
                      labelText: 'Type de document',
                      hintText: 'Ex. : CNI, passeport, NIF ou RCCM',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _choisirDocument,
                    icon: const Icon(Icons.upload_file_outlined, size: 18),
                    label: Text(_documentUrl.isEmpty
                        ? 'Ajouter le justificatif'
                        : 'Document ajouté'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _envoi ? null : _soumettre,
                    child: Text(_envoi ? 'Envoi…' : 'Soumettre'),
                  ),
                ],
              ),
            ),
            const PartnerSectionTitle('Historique'),
            if (_error != null)
              PartnerErrorBanner(message: _error!, onRetry: _charger),
            if (_loading)
              const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()))
            else if (_historique.isEmpty)
              const PartnerEmptyState(
                  message: 'Aucun élément', icon: Icons.verified_user_outlined),
            for (final s in _historique)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: PartnerCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${s['typeDocument'] ?? ''}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${_niveaux[s['niveauVise']] ?? s['niveauVise'] ?? ''}',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF64748B)),
                      ),
                      if ('${s['commentaireValidation'] ?? ''}'.isNotEmpty)
                        Text(
                          '${s['commentaireValidation']}',
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.errorRed),
                        ),
                      const SizedBox(height: 8),
                      PartnerStatusChip(statut: '${s['statut'] ?? ''}'),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
