import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/core/utils/json_utils.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';

/// Page « Mes devis » : liste, retrait, confirmation ou refus de l'acceptation (comme le web).
class BtpDevisPage extends ConsumerStatefulWidget {
  const BtpDevisPage({super.key});

  @override
  ConsumerState<BtpDevisPage> createState() => _BtpDevisPageState();
}

class _BtpDevisPageState extends ConsumerState<BtpDevisPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _devis = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  Future<void> _charger() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final liste = await ref.read(btpServiceProvider).mesDevis();
      if (!mounted) return;
      setState(() {
        _devis = liste;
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

  Future<void> _action(Future<void> Function() f, String ok) async {
    try {
      await f();
      if (!mounted) return;
      afficherSucces(context, ok);
      _charger();
    } catch (e) {
      if (!mounted) return;
      afficherErreur(context, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final svc = ref.read(btpServiceProvider);
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          PartnerPageHeader(
            titre: 'Mes devis',
            sousTitre:
                'Décrivez votre offre en étapes : le client voit le total, le délai et ce qui est compris.',
            action: Align(
              alignment: Alignment.centerLeft,
              child: FilledButton.icon(
                onPressed: () async {
                  final ok = await Navigator.of(context).push<bool>(
                    MaterialPageRoute(builder: (_) => const DevisFormScreen()),
                  );
                  if (ok == true) _charger();
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Nouveau devis'),
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: PartnerErrorBanner(message: _error!, onRetry: _charger),
            ),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else if (_devis.isEmpty)
            const PartnerEmptyState(
                message: 'Aucun élément', icon: Icons.description_outlined),
          for (final d in _devis)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: PartnerCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                              '${(d['projet'] as Map?)?['titre'] ?? 'Projet'}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 16)),
                        ),
                        PartnerStatusChip(statut: '${d['statut'] ?? ''}'),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                        '${formatFcfa(jInt(d['montantTotalFcfa']))} · ${d['delai'] ?? ''}',
                        style: const TextStyle(color: Color(0xFF475569))),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      alignment: WrapAlignment.end,
                      children: [
                        if (d['statut'] == 'ENVOYE' || d['statut'] == 'VU')
                          TextButton(
                            onPressed: () => _action(
                                () => svc.retirerDevis('${d['id']}'),
                                'Devis retiré.'),
                            child: const Text('Retirer'),
                          ),
                        if (d['statut'] == 'ACCEPTE_EN_ATTENTE') ...[
                          TextButton(
                            style: TextButton.styleFrom(
                                foregroundColor: AppColors.errorRed),
                            onPressed: () => _action(
                                () => svc.refuserAcceptationDevis('${d['id']}'),
                                'Acceptation refusée.'),
                            child: const Text('Refuser'),
                          ),
                          FilledButton(
                            onPressed: () => _action(
                                () => svc.confirmerDevis('${d['id']}'),
                                'Chantier créé avec les étapes du devis.'),
                            child: const Text('Confirmer et créer le chantier'),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Création d'un devis : projet, étapes, délai, validité, ce qui est compris (comme le web).
class DevisFormScreen extends ConsumerStatefulWidget {
  const DevisFormScreen({super.key, this.projetPreselectionne});

  final String? projetPreselectionne;

  @override
  ConsumerState<DevisFormScreen> createState() => _DevisFormScreenState();
}

class _Etape {
  _Etape();
  final libelle = TextEditingController();
  final montant = TextEditingController();
  final duree = TextEditingController();

  void dispose() {
    libelle.dispose();
    montant.dispose();
    duree.dispose();
  }
}

class _DevisFormScreenState extends ConsumerState<DevisFormScreen> {
  final _delai = TextEditingController();
  final _validite = TextEditingController(text: '30');
  final _compris = TextEditingController();
  final _nonCompris = TextEditingController();
  final _message = TextEditingController();
  final List<_Etape> _etapes = [_Etape()];
  List<Map<String, dynamic>> _projets = [];
  String? _projetId;
  bool _envoi = false;

  @override
  void initState() {
    super.initState();
    _projetId = widget.projetPreselectionne;
    _chargerProjets();
  }

  @override
  void dispose() {
    for (final c in [_delai, _validite, _compris, _nonCompris, _message]) {
      c.dispose();
    }
    for (final e in _etapes) {
      e.dispose();
    }
    super.dispose();
  }

  Future<void> _chargerProjets() async {
    try {
      final liste = await ref.read(btpServiceProvider).projetsOuverts();
      if (!mounted) return;
      setState(() => _projets = liste);
    } catch (e) {
      if (mounted) afficherErreur(context, errorMessage(e));
    }
  }

  int get _total =>
      _etapes.fold(0, (s, e) => s + (int.tryParse(e.montant.text.trim()) ?? 0));

  Future<void> _envoyer() async {
    final validite = int.tryParse(_validite.text.trim()) ?? 0;
    final etapes = <Map<String, dynamic>>[];
    for (final e in _etapes) {
      final libelle = e.libelle.text.trim();
      final montant = int.tryParse(e.montant.text.trim()) ?? 0;
      if (libelle.isEmpty || montant <= 0) continue;
      final duree = int.tryParse(e.duree.text.trim());
      etapes.add({
        'libelle': libelle,
        'montantFcfa': montant,
        if (duree != null && duree > 0) 'dureeJours': duree,
      });
    }
    if (_projetId == null ||
        etapes.isEmpty ||
        _delai.text.trim().isEmpty ||
        validite <= 0) {
      afficherAvertissement(context,
          'Projet, délai, validité et au moins une étape avec montant sont obligatoires.');
      return;
    }
    setState(() => _envoi = true);
    try {
      await ref.read(btpServiceProvider).envoyerDevis({
        'projetId': _projetId,
        'delai': _delai.text.trim(),
        'validiteJours': validite,
        'etapes': etapes,
        if (_compris.text.trim().isNotEmpty) 'compris': _compris.text.trim(),
        if (_nonCompris.text.trim().isNotEmpty)
          'nonCompris': _nonCompris.text.trim(),
        if (_message.text.trim().isNotEmpty) 'message': _message.text.trim(),
      });
      if (!mounted) return;
      afficherSucces(context, 'Devis envoyé au client.');
      Navigator.of(context).pop(true);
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
          title: const Text('Nouveau devis'),
          backgroundColor: Colors.white,
          elevation: 0),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          PartnerCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                DropdownButtonFormField<String>(
                  value: _projetId,
                  decoration: const InputDecoration(
                      labelText: 'Projet', border: OutlineInputBorder()),
                  items: [
                    for (final p in _projets)
                      DropdownMenuItem(
                          value: '${p['id']}',
                          child: Text('${p['titre'] ?? 'Projet'}')),
                  ],
                  onChanged: (v) => setState(() => _projetId = v),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _delai,
                  decoration: const InputDecoration(
                      labelText: 'Délai annoncé', border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _validite,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                      labelText: 'Validité du devis (jours)',
                      border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          const PartnerSectionTitle('Étapes et montants'),
          for (var i = 0; i < _etapes.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PartnerCard(
                child: Column(
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 13,
                          backgroundColor: const Color(0xFFEAF0F8),
                          child: Text('${i + 1}',
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.primaryBlue)),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _etapes[i].libelle,
                            decoration: const InputDecoration(
                                labelText: 'Étape (ex. Fondations)',
                                isDense: true),
                          ),
                        ),
                        if (_etapes.length > 1)
                          IconButton(
                            onPressed: () => setState(() {
                              _etapes[i].dispose();
                              _etapes.removeAt(i);
                            }),
                            icon: const Icon(Icons.delete_outline,
                                color: AppColors.errorRed),
                          ),
                      ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _etapes[i].montant,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                                labelText: 'Montant (FCFA)', isDense: true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _etapes[i].duree,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                                labelText: 'Jours', isDense: true),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          OutlinedButton.icon(
            onPressed: () => setState(() => _etapes.add(_Etape())),
            icon: const Icon(Icons.add, size: 18),
            label: const Text('Ajouter une étape'),
          ),
          const SizedBox(height: 16),
          PartnerCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _compris,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: 'Ce qui est compris',
                      border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _nonCompris,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: 'Ce qui n’est pas compris',
                      border: OutlineInputBorder()),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _message,
                  maxLines: 3,
                  decoration: const InputDecoration(
                      labelText: 'Message au client (facultatif)',
                      border: OutlineInputBorder()),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          PartnerCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total du devis',
                          style: TextStyle(
                              fontSize: 12, color: Color(0xFF64748B))),
                      Text(formatFcfa(_total),
                          style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 18,
                              color: AppColors.primaryBlue)),
                    ],
                  ),
                ),
                FilledButton(
                  onPressed: _envoi ? null : _envoyer,
                  child: Text(_envoi ? 'Envoi…' : 'Envoyer le devis'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
