import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/core/utils/json_utils.dart';
import 'package:gida_jari_mobile/features/partner/models/partner_models.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/modules/partner/profil/partner_profile_screen.dart';
import 'package:gida_jari_mobile/shared/models/user_profile.dart';
import 'package:gida_jari_mobile/modules/partner/accueil/accueil_screens.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_actions.dart';
import 'package:gida_jari_mobile/modules/partner/messagerie/messagerie_screens.dart';

import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';

/// Espace ONG / Institution : Appels d'offres et Mon profil (comme le web).
class OngShellScreen extends StatefulWidget {
  const OngShellScreen({super.key});

  @override
  State<OngShellScreen> createState() => _OngShellScreenState();
}

class _OngShellScreenState extends State<OngShellScreen> {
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
            AccueilOngPage(),
            OngAppelsOffresPage(),
            PartnerProfilePage(profileType: ProfileType.ongInstitution),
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
              icon: Icon(Icons.gavel_outlined),
              selectedIcon: Icon(Icons.gavel),
              label: 'Appels d’offres'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Mon profil'),
        ],
      ),
    );
  }
}

/// Page « Appels d'offres » : publication, liste « Mes appels d'offres ».
class OngAppelsOffresPage extends ConsumerStatefulWidget {
  const OngAppelsOffresPage({super.key});

  @override
  ConsumerState<OngAppelsOffresPage> createState() =>
      _OngAppelsOffresPageState();
}

class _OngAppelsOffresPageState extends ConsumerState<OngAppelsOffresPage> {
  final _titre = TextEditingController();
  final _cahier = TextEditingController();
  DateTime? _limite;
  bool _publishing = false;
  bool _loading = true;
  String? _error;
  List<AppelOffre> _appels = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _titre.dispose();
    _cahier.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final appels = await ref.read(ongServiceProvider).appelsOffres();
      if (!mounted) return;
      setState(() {
        _appels = appels;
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

  String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _fr(DateTime d) =>
      '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';

  Future<void> _choisirDate() async {
    final choisie = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 14)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (choisie != null) setState(() => _limite = choisie);
  }

  Future<void> _publier() async {
    final titre = _titre.text.trim();
    final cahier = _cahier.text.trim();
    if (titre.isEmpty || cahier.isEmpty || _limite == null) {
      afficherAvertissement(context,
          'Titre, cahier des charges et date limite sont obligatoires.');
      return;
    }
    setState(() => _publishing = true);
    try {
      await ref
          .read(ongServiceProvider)
          .publier(titre: titre, cahier: cahier, dateLimite: _iso(_limite!));
      if (!mounted) return;
      _titre.clear();
      _cahier.clear();
      setState(() {
        _limite = null;
        _publishing = false;
      });
      afficherSucces(context, 'Appel d’offres publié.');
      _charger();
    } catch (e) {
      if (!mounted) return;
      setState(() => _publishing = false);
      afficherErreur(context, errorMessage(e));
    }
  }

  Future<void> _cloturer(AppelOffre a) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clôturer cet appel d’offres ?'),
        content: const Text('Il n’acceptera plus de candidatures.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Clôturer')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(ongServiceProvider).cloturer(a.id);
      if (!mounted) return;
      afficherSucces(context, 'Appel d’offres clôturé.');
      _charger();
    } catch (e) {
      if (!mounted) return;
      afficherErreur(context, errorMessage(e));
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
            titre: 'Appels d’offres',
            sousTitre:
                'Publiez vos appels d’offres et suivez les candidatures reçues.',
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: PartnerCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Publier un appel d’offres',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _titre,
                    decoration: const InputDecoration(
                        labelText: 'Titre', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _cahier,
                    maxLines: 5,
                    decoration: const InputDecoration(
                        labelText: 'Cahier des charges',
                        alignLabelWithHint: true,
                        border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: _choisirDate,
                    icon: const Icon(Icons.event_outlined, size: 18),
                    label: Text(_limite == null
                        ? 'Date limite de dépôt'
                        : 'Date limite de dépôt : ${_fr(_limite!)}'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _publishing ? null : _publier,
                    icon: const Icon(Icons.send_outlined, size: 18),
                    label: Text(_publishing ? 'Publication…' : 'Publier'),
                  ),
                ],
              ),
            ),
          ),
          const PartnerSectionTitle('Mes appels d’offres'),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: PartnerErrorBanner(message: _error!, onRetry: _charger),
            ),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else if (_appels.isEmpty)
            const PartnerEmptyState(
                message: 'Aucun élément', icon: Icons.gavel_outlined),
          for (final a in _appels)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: PartnerCard(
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
                    if (a.dateLimite.isNotEmpty)
                      PartnerChip(
                          icone: Icons.event_outlined,
                          texte: 'Limite ${dateFr(a.dateLimite)}'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      alignment: WrapAlignment.end,
                      children: [
                        if (a.statut == 'PUBLIE')
                          TextButton(
                              onPressed: () => _cloturer(a),
                              child: const Text('Clôturer')),
                        FilledButton.tonal(
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) =>
                                    OngCandidaturesScreen(appel: a)),
                          ),
                          child: const Text('Candidatures reçues'),
                        ),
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

/// Page « Candidatures reçues » : classées par montant, décisions (comme le web).
class OngCandidaturesScreen extends ConsumerStatefulWidget {
  const OngCandidaturesScreen({super.key, required this.appel});

  final AppelOffre appel;

  @override
  ConsumerState<OngCandidaturesScreen> createState() =>
      _OngCandidaturesScreenState();
}

class _OngCandidaturesScreenState extends ConsumerState<OngCandidaturesScreen> {
  bool _loading = true;
  String? _error;
  List<Candidature> _liste = [];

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
      final liste =
          await ref.read(ongServiceProvider).candidatures(widget.appel.id);
      if (!mounted) return;
      setState(() {
        _liste = liste;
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

  bool get _attribue => _liste.any((c) => c.statut == 'RETENUE');

  Future<void> _decider(Candidature c, String statut, String question) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(question),
        content: statut == 'RETENUE'
            ? const Text(
                'Les autres candidatures seront non retenues et leurs auteurs prévenus.')
            : null,
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Confirmer')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(ongServiceProvider).statuer(c.id, statut);
      if (!mounted) return;
      afficherSucces(context, 'Décision enregistrée.');
      _charger();
    } catch (e) {
      if (!mounted) return;
      afficherErreur(context, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
          title: const Text('Candidatures reçues'),
          backgroundColor: Colors.white,
          elevation: 0),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            PartnerPageHeader(
              titre: widget.appel.titre,
              sousTitre:
                  'Évaluez les candidats puis retenez l’offre la plus adaptée.',
            ),
            if (_attribue)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(12)),
                child: const Text(
                  'Une offre est retenue : cet appel d’offres est attribué. Les autres candidatures sont non retenues et leurs auteurs sont prévenus.',
                  style: TextStyle(color: AppColors.successGreen),
                ),
              ),
            if (_error != null)
              PartnerErrorBanner(message: _error!, onRetry: _charger),
            if (_loading)
              const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()))
            else if (_liste.isEmpty)
              const PartnerEmptyState(
                message:
                    'Les candidatures apparaîtront ici dès qu’un prestataire répond.',
                icon: Icons.inbox_outlined,
              ),
            for (final c in _liste)
              Padding(
                  padding: const EdgeInsets.only(bottom: 12), child: _carte(c)),
          ],
        ),
      ),
    );
  }

  Widget _carte(Candidature c) {
    final peutDecider = c.statut == 'SOUMISE' || c.statut == 'EN_EVALUATION';
    return PartnerCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(c.candidat.isEmpty ? 'Candidat' : c.candidat,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, fontSize: 16)),
              ),
              PartnerStatusChip(statut: c.statut),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              const Icon(Icons.payments_outlined,
                  size: 18, color: AppColors.primaryBlue),
              const SizedBox(width: 6),
              const Text('Montant proposé',
                  style: TextStyle(color: Color(0xFF64748B), fontSize: 12)),
              const Spacer(),
              Text(formatFcfa(c.montant),
                  style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryBlue)),
            ],
          ),
          if (c.proposition.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(c.proposition,
                style: const TextStyle(color: Color(0xFF475569), height: 1.4)),
          ],
          if (peutDecider) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              alignment: WrapAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: () => ouvrirConversation(context, ref,
                      destinataireId: c.candidatId, titre: c.candidat),
                  icon: const Icon(Icons.chat_bubble_outline, size: 18),
                  label: const Text('Écrire'),
                ),
                if (c.statut == 'SOUMISE')
                  TextButton(
                    onPressed: () => _decider(c, 'EN_EVALUATION',
                        'Mettre cette offre en évaluation ?'),
                    child: const Text('En évaluation'),
                  ),
                if (!_attribue)
                  TextButton(
                    onPressed: () =>
                        _decider(c, 'REJETEE', 'Rejeter cette offre ?'),
                    style: TextButton.styleFrom(
                        foregroundColor: AppColors.errorRed),
                    child: const Text('Rejeter'),
                  ),
                if (!_attribue)
                  FilledButton(
                    onPressed: () =>
                        _decider(c, 'RETENUE', 'Retenir cette offre ?'),
                    child: const Text('Retenir'),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
