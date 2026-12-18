import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/core/utils/json_utils.dart';
import 'package:gida_jari_mobile/features/partner/models/partner_models.dart';
import 'package:gida_jari_mobile/features/partner/services/partner_services.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/modules/partner/profil/partner_profile_screen.dart';
import 'package:gida_jari_mobile/modules/partner/messagerie/messagerie_screens.dart';
import 'package:gida_jari_mobile/modules/partner/annuaire/annuaire_screens.dart';
import 'package:gida_jari_mobile/modules/partner/accueil/accueil_screens.dart';
import 'package:gida_jari_mobile/modules/partner/btp/projets_ouverts_page.dart';
import 'package:gida_jari_mobile/modules/partner/btp/devis_screens.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_actions.dart';
import 'package:gida_jari_mobile/modules/partner/kyc/kyc_screen.dart';
import 'package:gida_jari_mobile/shared/models/user_profile.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';

/// Espace Entreprise BTP : Appels d'offres, Devis, Chantiers, Annuaire, Mon profil (comme le web).
class BtpShellScreen extends StatefulWidget {
  const BtpShellScreen({super.key});

  @override
  State<BtpShellScreen> createState() => _BtpShellScreenState();
}

class _BtpShellScreenState extends State<BtpShellScreen> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
        title: const Text('Gida Jari',
            style: TextStyle(fontWeight: FontWeight.w700)),
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primaryBlue,
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Messagerie',
            icon: const Icon(Icons.chat_bubble_outline),
            onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MessagerieListePage())),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: _index,
          children: const [
            AccueilBtpPage(),
            BtpProjetsTab(),
            BtpDevisPage(),
            BtpChantiersPage(),
            PartnerProfilePage(profileType: ProfileType.entrepriseBtp),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home),
              label: 'Accueil'),
          NavigationDestination(
              icon: Icon(Icons.folder_open_outlined),
              selectedIcon: Icon(Icons.folder_open),
              label: 'Projets'),
          NavigationDestination(
              icon: Icon(Icons.description_outlined),
              selectedIcon: Icon(Icons.description),
              label: 'Devis'),
          NavigationDestination(
              icon: Icon(Icons.construction_outlined),
              selectedIcon: Icon(Icons.construction),
              label: 'Chantiers'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Profil'),
        ],
      ),
    );
  }
}

/// Page « Appels d'offres » : recherche, liste, candidature, mes candidatures.
class BtpAppelsOffresPage extends ConsumerStatefulWidget {
  const BtpAppelsOffresPage({super.key});

  @override
  ConsumerState<BtpAppelsOffresPage> createState() =>
      _BtpAppelsOffresPageState();
}

class _BtpAppelsOffresPageState extends ConsumerState<BtpAppelsOffresPage> {
  final _recherche = TextEditingController();
  String _q = '';
  bool _loading = true;
  String? _error;
  List<AppelOffre> _appels = [];
  List<Candidature> _candidatures = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final svc = ref.read(btpServiceProvider);
      final appels = await svc.appelsOffres();
      final candidatures = await svc.mesCandidatures();
      if (!mounted) return;
      setState(() {
        _appels = appels;
        _candidatures = candidatures;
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

  bool _dejaCandidat(String appelId) =>
      _candidatures.any((c) => c.appelId == appelId);

  @override
  Widget build(BuildContext context) {
    final filtres = _appels
        .where((a) =>
            _q.isEmpty ||
            a.titre.toLowerCase().contains(_q) ||
            a.cahier.toLowerCase().contains(_q))
        .toList();
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const PartnerPageHeader(
            titre: 'Appels d’offres',
            sousTitre:
                'Recherchez les appels d’offres et suivez vos candidatures.',
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              controller: _recherche,
              onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Mot-clé : forage, école, route…',
                prefixIcon: const Icon(Icons.search),
                filled: true,
                fillColor: Colors.white,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: PartnerErrorBanner(message: _error!, onRetry: _charger),
            ),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else if (filtres.isEmpty)
            const PartnerEmptyState(
                message:
                    'Aucun appel d’offres ne correspond à votre recherche.',
                icon: Icons.gavel_outlined),
          for (final a in filtres)
            Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: _carteAppel(a)),
          if (_candidatures.isNotEmpty) ...[
            const PartnerSectionTitle('Mes candidatures'),
            for (final c in _candidatures)
              Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: _carteCandidature(c)),
          ],
        ],
      ),
    );
  }

  Widget _carteAppel(AppelOffre a) {
    final candidat = _dejaCandidat(a.id);
    return PartnerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(a.titre,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16)),
              ),
              PartnerStatusChip(statut: a.statut),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (a.institution.isNotEmpty)
                PartnerChip(
                    icone: Icons.account_balance_outlined,
                    texte: a.institution),
              if (a.dateLimite.isNotEmpty)
                PartnerChip(
                    icone: Icons.event_outlined,
                    texte: 'Date limite de dépôt : ${dateFr(a.dateLimite)}'),
            ],
          ),
          if (a.cahier.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(a.cahier,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFF475569), height: 1.4)),
          ],
          const SizedBox(height: 12),
          if (candidat)
            const Text('Candidature envoyée',
                style: TextStyle(
                    color: AppColors.successGreen, fontWeight: FontWeight.w600))
          else if (a.statut == 'PUBLIE')
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.icon(
                onPressed: () => _candidater(a),
                icon: const Icon(Icons.send_outlined, size: 18),
                label: const Text('Candidater'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _carteCandidature(Candidature c) {
    return PartnerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                    c.appelTitre.isEmpty ? 'Appel d’offres' : c.appelTitre,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
              PartnerStatusChip(statut: c.statut),
            ],
          ),
          const SizedBox(height: 6),
          Text('Montant proposé : ${formatFcfa(c.montant)}',
              style: const TextStyle(color: Color(0xFF475569))),
          if (c.statut == 'RETENUE')
            const Padding(
              padding: EdgeInsets.only(top: 6),
              child: Text('Votre offre est retenue.',
                  style: TextStyle(
                      color: AppColors.successGreen,
                      fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }

  Future<void> _candidater(AppelOffre a) async {
    final montantCtrl = TextEditingController();
    final propositionCtrl = TextEditingController();
    final confirme = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(a.titre,
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 16),
            const Text('Proposition technique et commerciale',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: propositionCtrl,
              maxLines: 5,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            const Text('Montant proposé (FCFA)',
                style: TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 6),
            TextField(
              controller: montantCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('Annuler')),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Envoyer')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
    final montant = int.tryParse(montantCtrl.text.trim()) ?? 0;
    final proposition = propositionCtrl.text.trim();
    montantCtrl.dispose();
    propositionCtrl.dispose();
    if (confirme != true || !mounted) return;
    if (montant <= 0 || proposition.isEmpty) {
      afficherAvertissement(
          context, 'Renseignez la proposition et le montant.');
      return;
    }
    try {
      await ref.read(btpServiceProvider).candidater(
          appelId: a.id, proposition: proposition, montant: montant);
      if (!mounted) return;
      afficherSucces(context, 'Candidature envoyée.');
      _charger();
    } catch (e) {
      if (!mounted) return;
      afficherErreur(context, errorMessage(e));
    }
  }
}

/// Page « Mes chantiers » : liste avec avancement, ouverture du détail.
class BtpChantiersPage extends ConsumerStatefulWidget {
  const BtpChantiersPage({super.key});

  @override
  ConsumerState<BtpChantiersPage> createState() => _BtpChantiersPageState();
}

class _BtpChantiersPageState extends ConsumerState<BtpChantiersPage> {
  bool _loading = true;
  String? _error;
  List<ChantierResume> _chantiers = [];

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
      final liste = await ref.read(btpServiceProvider).chantiers();
      if (!mounted) return;
      setState(() {
        _chantiers = liste;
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

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const PartnerPageHeader(
            titre: 'Mes chantiers',
            sousTitre:
                'Chaque étape est payée après validation, avec une preuve.',
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: PartnerErrorBanner(message: _error!, onRetry: _charger),
            ),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else if (_chantiers.isEmpty)
            const PartnerEmptyState(
              message:
                  'Aucun chantier pour le moment. Un chantier se crée quand un devis accepté est confirmé.',
              icon: Icons.construction_outlined,
            ),
          for (final c in _chantiers)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => BtpChantierDetailScreen(
                          chantierId: c.id, titre: c.projetTitre)),
                ),
                child: PartnerCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(c.projetTitre,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700, fontSize: 16)),
                          ),
                          PartnerStatusChip(statut: c.statut),
                        ],
                      ),
                      if (c.lieu.isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: PartnerChip(
                              icone: Icons.place_outlined, texte: c.lieu),
                        ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: c.etapesTotal == 0
                              ? 0
                              : c.etapesValidees / c.etapesTotal,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                          '${c.etapesValidees} / ${c.etapesTotal} étapes validées',
                          style: const TextStyle(
                              fontSize: 12, color: Color(0xFF64748B))),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Détail d'un chantier : montants, étapes et preuves (photo + position GPS), comme le web.
class BtpChantierDetailScreen extends ConsumerStatefulWidget {
  const BtpChantierDetailScreen(
      {super.key, required this.chantierId, required this.titre});

  final String chantierId;
  final String titre;

  @override
  ConsumerState<BtpChantierDetailScreen> createState() =>
      _BtpChantierDetailScreenState();
}

class _BtpChantierDetailScreenState
    extends ConsumerState<BtpChantierDetailScreen> {
  bool _loading = true;
  bool _envoi = false;
  String? _error;
  Map<String, dynamic> _c = {};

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
      final json =
          await ref.read(btpServiceProvider).chantierDetail(widget.chantierId);
      if (!mounted) return;
      setState(() {
        _c = json;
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

  /// Envoi d'une preuve : photo (appareil ou galerie) + position facultative.
  Future<void> _envoyerPreuve(Map<String, dynamic> etape) async {
    final camera = await showModalBottomSheet<bool>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: const Text('Prendre une photo'),
            onTap: () => Navigator.pop(ctx, true),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choisir dans la galerie'),
            onTap: () => Navigator.pop(ctx, false),
          ),
        ]),
      ),
    );
    if (camera == null) return;
    final chemin = await choisirPhoto(camera: camera);
    if (chemin == null || !mounted) return;
    setState(() => _envoi = true);
    try {
      final url = await ref.read(fichierServiceProvider).televerser(chemin);
      final position = await positionActuelle();
      await ref.read(btpServiceProvider).preuveEtape(
            jalonId: '${etape['id']}',
            photoUrl: url,
            latitude: position?.latitude,
            longitude: position?.longitude,
          );
      if (!mounted) return;
      afficherSucces(
          context,
          position == null
              ? 'Preuve envoyée (sans position).'
              : 'Preuve envoyée avec votre position.');
      _charger();
    } catch (e) {
      if (mounted) afficherErreur(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _envoi = false);
    }
  }

  void _voirPreuve(String urls) {
    final premiere = urls.split(',').first.trim();
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        child: Image.network(urlComplete(premiere),
            errorBuilder: (_, __, ___) => const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('Photo indisponible'),
                )),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final etapes = ((_c['etapes'] as List?) ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final prestataire = _c['monRole'] == 'PRESTATAIRE';
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
          title: Text(widget.titre),
          backgroundColor: Colors.white,
          elevation: 0),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _charger,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (_error != null)
                    PartnerErrorBanner(message: _error!, onRetry: _charger),
                  PartnerCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(widget.titre,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 16)),
                            ),
                            PartnerStatusChip(statut: '${_c['statut'] ?? ''}'),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                            'Total : ${formatFcfa(jInt(_c['montantTotalFcfa']))}'),
                        Text(
                            'Sécurisé : ${formatFcfa(jInt(_c['montantDeposeFcfa']))}'),
                        Text(
                            'Versé : ${formatFcfa(jInt(_c['montantVerseFcfa']))}'),
                      ],
                    ),
                  ),
                  const PartnerSectionTitle('Étapes'),
                  for (final e in etapes)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: PartnerCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                CircleAvatar(
                                  radius: 14,
                                  backgroundColor: const Color(0xFFEAF0F8),
                                  child: Text('${e['numero'] ?? ''}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.primaryBlue)),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('${e['libelle'] ?? ''}',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600)),
                                      Text(formatFcfa(jInt(e['montantFcfa'])),
                                          style: const TextStyle(
                                              fontSize: 12,
                                              color: Color(0xFF64748B))),
                                    ],
                                  ),
                                ),
                                PartnerStatusChip(
                                    statut: '${e['statut'] ?? ''}'),
                              ],
                            ),
                            if (e['statut'] == 'CORRECTION_DEMANDEE' &&
                                '${e['commentaireClient'] ?? ''}'.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                    'Correction demandée : ${e['commentaireClient']}',
                                    style: const TextStyle(
                                        color: AppColors.errorRed)),
                              ),
                            Wrap(
                              spacing: 8,
                              alignment: WrapAlignment.end,
                              children: [
                                if ('${e['preuvePhotoUrls'] ?? ''}'.isNotEmpty)
                                  TextButton.icon(
                                    onPressed: () =>
                                        _voirPreuve('${e['preuvePhotoUrls']}'),
                                    icon: const Icon(Icons.image_outlined,
                                        size: 18),
                                    label: const Text('Voir la preuve'),
                                  ),
                                if (prestataire &&
                                    (e['statut'] == 'ARGENT_SECURISE' ||
                                        e['statut'] == 'CORRECTION_DEMANDEE'))
                                  FilledButton.icon(
                                    onPressed:
                                        _envoi ? null : () => _envoyerPreuve(e),
                                    icon: const Icon(Icons.send_outlined,
                                        size: 18),
                                    label: Text(_envoi
                                        ? 'Envoi…'
                                        : 'Envoyer une preuve'),
                                  ),
                              ],
                            ),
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
