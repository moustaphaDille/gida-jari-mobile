import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/core/utils/json_utils.dart';
import 'package:gida_jari_mobile/features/auth/providers/auth_providers.dart';
import 'package:gida_jari_mobile/features/partner/models/partner_models.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/modules/partner/profil/partner_profile_screen.dart';
import 'package:gida_jari_mobile/shared/models/user_profile.dart';
import 'package:gida_jari_mobile/modules/partner/accueil/accueil_screens.dart';
import 'package:gida_jari_mobile/modules/partner/messagerie/messagerie_screens.dart';

import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';

/// Espace Fournisseur de matériaux : Mon catalogue et Mon profil (comme le web).
class FournisseurShellScreen extends StatefulWidget {
  const FournisseurShellScreen({super.key});

  @override
  State<FournisseurShellScreen> createState() => _FournisseurShellScreenState();
}

class _FournisseurShellScreenState extends State<FournisseurShellScreen> {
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
            AccueilFournisseurPage(),
            FournisseurCataloguePage(),
            PartnerProfilePage(profileType: ProfileType.fournisseurMateriaux),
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
              icon: Icon(Icons.inventory_2_outlined),
              selectedIcon: Icon(Icons.inventory_2),
              label: 'Mon catalogue'),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              selectedIcon: Icon(Icons.person),
              label: 'Mon profil'),
        ],
      ),
    );
  }
}

/// Page « Mon catalogue » : formulaire d'ajout ou de modification, puis liste des produits.
class FournisseurCataloguePage extends ConsumerStatefulWidget {
  const FournisseurCataloguePage({super.key});

  @override
  ConsumerState<FournisseurCataloguePage> createState() =>
      _FournisseurCataloguePageState();
}

class _FournisseurCataloguePageState
    extends ConsumerState<FournisseurCataloguePage> {
  final _nom = TextEditingController();
  final _categorie = TextEditingController();
  final _unite = TextEditingController();
  final _prix = TextEditingController();
  final _stock = TextEditingController();
  bool _actif = true;
  String? _editionId;
  bool _saving = false;
  bool _loading = true;
  String? _error;
  List<ProduitCatalogue> _produits = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    for (final c in [_nom, _categorie, _unite, _prix, _stock]) {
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
      final id = await ref.read(tokenStorageProvider).readUserId() ?? '';
      final produits = await ref.read(fournisseurServiceProvider).catalogue(id);
      if (!mounted) return;
      setState(() {
        _produits = produits;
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

  void _editer(ProduitCatalogue p) {
    setState(() {
      _editionId = p.id;
      _nom.text = p.nom;
      _categorie.text = p.categorie;
      _unite.text = p.unite;
      _prix.text = '${p.prix}';
      _stock.text = '${p.stock}';
      _actif = p.actif;
    });
  }

  void _annuler() {
    setState(() {
      _editionId = null;
      for (final c in [_nom, _categorie, _unite, _prix, _stock]) {
        c.clear();
      }
      _actif = true;
    });
  }

  Future<void> _enregistrer() async {
    final nom = _nom.text.trim();
    final prix = int.tryParse(_prix.text.trim()) ?? -1;
    final stock = int.tryParse(_stock.text.trim()) ?? -1;
    if (nom.isEmpty || prix < 0 || stock < 0) {
      afficherAvertissement(context, 'Nom, prix et stock sont obligatoires.');
      return;
    }
    final produit = ProduitCatalogue(
      nom: nom,
      categorie: _categorie.text.trim(),
      unite: _unite.text.trim(),
      prix: prix,
      stock: stock,
      actif: _actif,
    );
    setState(() => _saving = true);
    try {
      final svc = ref.read(fournisseurServiceProvider);
      if (_editionId == null) {
        await svc.ajouter(produit);
      } else {
        await svc.modifier(_editionId!, produit);
      }
      if (!mounted) return;
      setState(() => _saving = false);
      afficherSucces(context, 'Catalogue mis à jour.');
      _annuler();
      _charger();
    } catch (e) {
      if (!mounted) return;
      setState(() => _saving = false);
      afficherErreur(context, errorMessage(e));
    }
  }

  Future<void> _supprimer(ProduitCatalogue p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Retirer « ${p.nom} » ?'),
        content: const Text('Les acheteurs ne verront plus ce produit.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Annuler')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Retirer')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await ref.read(fournisseurServiceProvider).supprimer(p.id);
      if (!mounted) return;
      afficherSucces(context, 'Produit retiré.');
      _charger();
    } catch (e) {
      if (!mounted) return;
      afficherErreur(context, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final edition = _editionId != null;
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          PartnerPageHeader(
            titre: 'Mon catalogue',
            sousTitre: 'Gérez vos produits, vos prix et vos stocks.',
            action: Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => Scaffold(
                      appBar: AppBar(
                          title: const Text('Ma boutique'),
                          backgroundColor: Colors.white),
                      body: const PartnerProfilePage(
                          profileType: ProfileType.fournisseurMateriaux),
                    ),
                  ),
                ),
                icon: const Icon(Icons.storefront_outlined, size: 18),
                label: const Text('Ma boutique'),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: PartnerCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(edition ? 'Modifier' : 'Ajouter',
                            style: const TextStyle(
                                fontWeight: FontWeight.w700, fontSize: 16)),
                      ),
                      if (edition)
                        const PartnerChip(
                            icone: Icons.edit_outlined, texte: 'Édition'),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _champ('Nom', _nom),
                  _champ('Catégorie', _categorie),
                  _champ('Unité', _unite),
                  Row(
                    children: [
                      Expanded(
                          child: _champ('Prix (FCFA)', _prix, nombre: true)),
                      const SizedBox(width: 12),
                      Expanded(child: _champ('Stock', _stock, nombre: true)),
                    ],
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.leading,
                    title: const Text('Visible des acheteurs'),
                    value: _actif,
                    onChanged: (v) => setState(() => _actif = v ?? true),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      if (edition)
                        TextButton(
                            onPressed: _annuler, child: const Text('Annuler')),
                      const SizedBox(width: 8),
                      FilledButton(
                        onPressed: _saving ? null : _enregistrer,
                        child:
                            Text(_saving ? 'Enregistrement…' : 'Enregistrer'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const PartnerSectionTitle('Produits'),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
              child: PartnerErrorBanner(message: _error!, onRetry: _charger),
            ),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else if (_produits.isEmpty)
            const PartnerEmptyState(
                message: 'Aucun élément', icon: Icons.inventory_2_outlined),
          for (final p in _produits)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: PartnerCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(p.nom,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700)),
                              if (p.categorie.isNotEmpty)
                                Text(p.categorie,
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: Color(0xFF64748B))),
                            ],
                          ),
                        ),
                        _badgeVisible(p.actif),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                            '${formatFcfa(p.prix)} / ${p.unite.isEmpty ? 'unité' : p.unite}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryBlue)),
                        const Spacer(),
                        Text('Stock : ${p.stock}',
                            style: TextStyle(
                                color: p.stock < 10
                                    ? AppColors.warningOrange
                                    : const Color(0xFF475569),
                                fontWeight: p.stock < 10
                                    ? FontWeight.w700
                                    : FontWeight.w400)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          onPressed: () => _editer(p),
                          icon: const Icon(Icons.edit_outlined, size: 18),
                          label: const Text('Modifier'),
                        ),
                        IconButton(
                          tooltip: 'Retirer',
                          onPressed: () => _supprimer(p),
                          icon: const Icon(Icons.delete_outline,
                              color: AppColors.errorRed),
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

  Widget _champ(String libelle, TextEditingController c,
      {bool nombre = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: TextField(
        controller: c,
        keyboardType: nombre ? TextInputType.number : TextInputType.text,
        decoration: InputDecoration(
            labelText: libelle, border: const OutlineInputBorder()),
      ),
    );
  }

  Widget _badgeVisible(bool visible) {
    final couleur = visible ? AppColors.successGreen : const Color(0xFF64748B);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: couleur.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(visible ? 'Visible' : 'Masqué',
          style: TextStyle(
              color: couleur, fontSize: 12, fontWeight: FontWeight.w600)),
    );
  }
}
