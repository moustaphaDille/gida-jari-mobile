import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/core/utils/json_utils.dart';
import 'package:gida_jari_mobile/features/auth/providers/auth_providers.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/modules/partner/annuaire/annuaire_screens.dart';
import 'package:gida_jari_mobile/modules/partner/btp/projets_ouverts_page.dart';
import 'package:gida_jari_mobile/modules/partner/fournisseur/fournisseur_screens.dart';
import 'package:gida_jari_mobile/modules/partner/kyc/kyc_screen.dart';
import 'package:gida_jari_mobile/modules/partner/messagerie/messagerie_screens.dart';
import 'package:gida_jari_mobile/modules/partner/ong/ong_screens.dart';
import 'package:gida_jari_mobile/modules/partner/portfolio/portfolio_screen.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';

/// Ouvre une page complète depuis l'accueil (avec son en-tête et le bouton retour).
void ouvrirPage(BuildContext context, String titre, Widget page) {
  Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => Scaffold(
      backgroundColor: const Color(0xFFF7F9FC),
      appBar: AppBar(
          title: Text(titre), backgroundColor: Colors.white, elevation: 0),
      body: SafeArea(child: page),
    ),
  ));
}

/// Accès rapide, identique au menu du web.
class AccesRapide extends StatelessWidget {
  const AccesRapide(
      {super.key,
      required this.icone,
      required this.titre,
      required this.onTap});

  final IconData icone;
  final String titre;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: PartnerCard(
        child: ListTile(
          contentPadding: EdgeInsets.zero,
          leading: CircleAvatar(
            backgroundColor: const Color(0xFFEAF0F8),
            child: Icon(icone, color: AppColors.primaryBlue),
          ),
          title: Text(
            titre,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: onTap,
        ),
      ),
    );
  }
}

/// Accueil Entreprise BTP : statistiques, accès rapides, mes publications récentes.
class AccueilBtpPage extends ConsumerStatefulWidget {
  const AccueilBtpPage({super.key});

  @override
  ConsumerState<AccueilBtpPage> createState() => _AccueilBtpPageState();
}

class _AccueilBtpPageState extends ConsumerState<AccueilBtpPage> {
  bool _loading = true;
  String? _error;
  int _projets = 0,
      _appels = 0,
      _candidatures = 0,
      _devisAttente = 0,
      _chantiers = 0;
  List<Map<String, dynamic>> _recents = [];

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
      final svc = ref.read(btpServiceProvider);
      final projets = await svc.projetsOuverts();
      final appels = await svc.appelsOffres();
      final candidatures = await svc.mesCandidatures();
      final devis = await svc.mesDevis();
      final chantiers = await svc.chantiers();
      if (!mounted) return;
      setState(() {
        _projets = projets.length;
        _appels = appels.where((a) => a.statut == 'PUBLIE').length;
        _candidatures = candidatures.length;
        _devisAttente = devis
            .where((d) =>
                d['statut'] == 'ENVOYE' ||
                d['statut'] == 'VU' ||
                d['statut'] == 'ACCEPTE_EN_ATTENTE')
            .length;
        _chantiers = chantiers.where((c) => c.statut == 'EN_COURS').length;
        _recents = devis.take(3).toList();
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
              titre: 'Accueil', sousTitre: 'Votre activité en un coup d’œil.'),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: PartnerErrorBanner(message: _error!, onRetry: _charger),
            ),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1,
                children: [
                  PartnerStatCard(
                      label: 'Projets ouverts',
                      value: '$_projets',
                      icon: Icons.folder_open_outlined),
                  PartnerStatCard(
                      label: 'Appels d’offres publiés',
                      value: '$_appels',
                      icon: Icons.gavel_outlined,
                      color: AppColors.goldAccent),
                  PartnerStatCard(
                      label: 'Mes candidatures',
                      value: '$_candidatures',
                      icon: Icons.send_outlined,
                      color: AppColors.successGreen),
                  PartnerStatCard(
                      label: 'Devis en attente',
                      value: '$_devisAttente',
                      icon: Icons.description_outlined,
                      color: AppColors.warningOrange),
                  PartnerStatCard(
                      label: 'Chantiers en cours',
                      value: '$_chantiers',
                      icon: Icons.construction_outlined),
                ],
              ),
            ),
            const PartnerSectionTitle('Accès rapides'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(children: [
                AccesRapide(
                  icone: Icons.folder_open_outlined,
                  titre: 'Projets ouverts',
                  onTap: () => ouvrirPage(
                      context, 'Projets ouverts', const BtpProjetsTab()),
                ),
                AccesRapide(
                  icone: Icons.storefront_outlined,
                  titre: 'Annuaire',
                  onTap: () =>
                      ouvrirPage(context, 'Annuaire', const AnnuairePage()),
                ),
                AccesRapide(
                  icone: Icons.chat_bubble_outline,
                  titre: 'Messagerie',
                  onTap: () => ouvrirPage(
                      context, 'Messagerie', const MessagerieListePage()),
                ),
                AccesRapide(
                  icone: Icons.verified_user_outlined,
                  titre: 'Vérifier mes documents',
                  onTap: () => ouvrirPage(
                      context, 'Vérifier mes documents', const KycPage()),
                ),
                AccesRapide(
                  icone: Icons.photo_library_outlined,
                  titre: 'Portfolio',
                  onTap: () =>
                      ouvrirPage(context, 'Portfolio', const PortfolioPage()),
                ),
              ]),
            ),
            const PartnerSectionTitle('Mes publications récentes'),
            if (_recents.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text('Vous n’avez pas encore envoyé de devis.',
                    style: TextStyle(color: Color(0xFF64748B))),
              ),
            for (final d in _recents)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: PartnerCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${(d['projet'] as Map?)?['titre'] ?? 'Devis'}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      PartnerStatusChip(statut: '${d['statut'] ?? ''}'),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Accueil ONG : appels d'offres publiés, attribués, clôturés, et mes publications.
class AccueilOngPage extends ConsumerStatefulWidget {
  const AccueilOngPage({super.key});

  @override
  ConsumerState<AccueilOngPage> createState() => _AccueilOngPageState();
}

class _AccueilOngPageState extends ConsumerState<AccueilOngPage> {
  bool _loading = true;
  String? _error;
  int _publies = 0, _attribues = 0, _clotures = 0;
  List<Map<String, dynamic>> _recents = [];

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
      final liste = await ref.read(ongServiceProvider).appelsOffres();
      if (!mounted) return;
      setState(() {
        _publies = liste.where((a) => a.statut == 'PUBLIE').length;
        _attribues = liste.where((a) => a.statut == 'ATTRIBUE').length;
        _clotures = liste.where((a) => a.statut == 'CLOTURE').length;
        _recents = liste
            .take(3)
            .map<Map<String, dynamic>>((a) =>
                {'titre': a.titre, 'statut': a.statut, 'limite': a.dateLimite})
            .toList();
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
              titre: 'Accueil',
              sousTitre:
                  'Publiez vos appels d’offres et suivez les offres reçues.'),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: PartnerErrorBanner(message: _error!, onRetry: _charger),
            ),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1,
                children: [
                  PartnerStatCard(
                      label: 'Publiés',
                      value: '$_publies',
                      icon: Icons.campaign_outlined),
                  PartnerStatCard(
                      label: 'Attribués',
                      value: '$_attribues',
                      icon: Icons.verified_outlined,
                      color: AppColors.successGreen),
                  PartnerStatCard(
                      label: 'Clôturés',
                      value: '$_clotures',
                      icon: Icons.lock_outline,
                      color: AppColors.goldAccent),
                ],
              ),
            ),
            const PartnerSectionTitle('Accès rapides'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(children: [
                AccesRapide(
                  icone: Icons.gavel_outlined,
                  titre: 'Appels d’offres et candidatures',
                  onTap: () => ouvrirPage(
                      context, 'Appels d’offres', const OngAppelsOffresPage()),
                ),
                AccesRapide(
                  icone: Icons.chat_bubble_outline,
                  titre: 'Messagerie',
                  onTap: () => ouvrirPage(
                      context, 'Messagerie', const MessagerieListePage()),
                ),
              ]),
            ),
            const PartnerSectionTitle('Mes publications récentes'),
            if (_recents.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text('Vous n’avez pas encore publié d’appel d’offres.',
                    style: TextStyle(color: Color(0xFF64748B))),
              ),
            for (final a in _recents)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: PartnerCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${a['titre']}',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 8),
                      PartnerStatusChip(statut: '${a['statut']}'),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Accueil Fournisseur : catalogue, stocks, mes produits récents.
class AccueilFournisseurPage extends ConsumerStatefulWidget {
  const AccueilFournisseurPage({super.key});

  @override
  ConsumerState<AccueilFournisseurPage> createState() =>
      _AccueilFournisseurPageState();
}

class _AccueilFournisseurPageState
    extends ConsumerState<AccueilFournisseurPage> {
  bool _loading = true;
  String? _error;
  int _total = 0, _visibles = 0, _stockBas = 0;
  List<ProduitApercu> _recents = [];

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
      final id = await ref.read(tokenStorageProvider).readUserId() ?? '';
      final produits = await ref.read(fournisseurServiceProvider).catalogue(id);
      if (!mounted) return;
      setState(() {
        _total = produits.length;
        _visibles = produits.where((p) => p.actif).length;
        _stockBas = produits.where((p) => p.stock < 10).length;
        _recents = produits
            .take(3)
            .map((p) => ProduitApercu(p.nom, p.prix, p.stock))
            .toList();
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
              titre: 'Accueil',
              sousTitre: 'Vos produits, vos prix et vos stocks.'),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: PartnerErrorBanner(message: _error!, onRetry: _charger),
            ),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 1,
                children: [
                  PartnerStatCard(
                      label: 'Produits au catalogue',
                      value: '$_total',
                      icon: Icons.inventory_2_outlined),
                  PartnerStatCard(
                      label: 'Produits visibles',
                      value: '$_visibles',
                      icon: Icons.visibility_outlined,
                      color: AppColors.successGreen),
                  PartnerStatCard(
                      label: 'Stocks faibles (< 10)',
                      value: '$_stockBas',
                      icon: Icons.warning_amber_outlined,
                      color: AppColors.warningOrange),
                ],
              ),
            ),
            const PartnerSectionTitle('Accès rapides'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(children: [
                AccesRapide(
                  icone: Icons.inventory_2_outlined,
                  titre: 'Mon catalogue',
                  onTap: () => ouvrirPage(context, 'Mon catalogue',
                      const FournisseurCataloguePage()),
                ),
                AccesRapide(
                  icone: Icons.chat_bubble_outline,
                  titre: 'Messagerie',
                  onTap: () => ouvrirPage(
                      context, 'Messagerie', const MessagerieListePage()),
                ),
              ]),
            ),
            const PartnerSectionTitle('Mes produits récents'),
            if (_recents.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: Text('Votre catalogue est vide.',
                    style: TextStyle(color: Color(0xFF64748B))),
              ),
            for (final p in _recents)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                child: PartnerCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        p.nom,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatFcfa(p.prix)} · stock ${p.stock}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          color: p.stock < 10
                              ? AppColors.warningOrange
                              : const Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

/// Aperçu d'un produit pour l'accueil.
class ProduitApercu {
  const ProduitApercu(this.nom, this.prix, this.stock);
  final String nom;
  final int prix;
  final int stock;
}
