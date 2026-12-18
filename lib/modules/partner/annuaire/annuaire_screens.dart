import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/core/utils/json_utils.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/modules/partner/messagerie/messagerie_screens.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_actions.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';

/// Annuaire : professionnels et matériaux, comme la page du web.
class AnnuairePage extends ConsumerStatefulWidget {
  const AnnuairePage({super.key});

  @override
  ConsumerState<AnnuairePage> createState() => _AnnuairePageState();
}

class _AnnuairePageState extends ConsumerState<AnnuairePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PartnerPageHeader(
          titre: 'Annuaire',
          sousTitre:
              'Trouvez un professionnel, ou comparez les matériaux des fournisseurs.',
        ),
        TabBar(
          controller: _tabs,
          labelColor: AppColors.primaryBlue,
          indicatorColor: AppColors.primaryBlue,
          tabs: const [Tab(text: 'Professionnels'), Tab(text: 'Matériaux')],
        ),
        Expanded(
          child: TabBarView(
              controller: _tabs,
              children: const [_Professionnels(), _Materiaux()]),
        ),
      ],
    );
  }
}

class _Professionnels extends ConsumerStatefulWidget {
  const _Professionnels();

  @override
  ConsumerState<_Professionnels> createState() => _ProfessionnelsState();
}

class _ProfessionnelsState extends ConsumerState<_Professionnels> {
  String _type = '';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _pros = [];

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
          await ref.read(btpServiceProvider).professionnels(type: _type);
      if (!mounted) return;
      setState(() {
        _pros = liste;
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
        padding: const EdgeInsets.all(20),
        children: [
          DropdownButtonFormField<String>(
            value: _type,
            decoration: const InputDecoration(
                labelText: 'Métier', border: OutlineInputBorder()),
            items: const [
              DropdownMenuItem(value: '', child: Text('Tous')),
              DropdownMenuItem(value: 'ARTISAN', child: Text('Artisan')),
              DropdownMenuItem(
                  value: 'ENTREPRISE_BTP', child: Text('Entreprise BTP')),
              DropdownMenuItem(
                  value: 'INGENIEUR_ARCHITECTE',
                  child: Text('Ingénieur / Architecte')),
            ],
            onChanged: (v) {
              setState(() => _type = v ?? '');
              _charger();
            },
          ),
          const SizedBox(height: 12),
          if (_error != null)
            PartnerErrorBanner(message: _error!, onRetry: _charger),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else if (_pros.isEmpty)
            const PartnerEmptyState(
                message: 'Aucun professionnel ne correspond.',
                icon: Icons.people_outline),
          for (final p in _pros)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PartnerCard(
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('${p['nom'] ?? ''}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${p['metier'] ?? p['type'] ?? ''}${(p['zone'] ?? '') == '' ? '' : ' · ${p['zone']}'}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _fiche('${p['id']}', '${p['nom'] ?? ''}'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _fiche(String id, String nom) async {
    try {
      final f = await ref.read(btpServiceProvider).fichePrestataire(id);
      if (!mounted) return;
      showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (ctx) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nom,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, fontSize: 18)),
              const SizedBox(height: 8),
              if ('${f['presentation'] ?? ''}'.isNotEmpty)
                Text('${f['presentation']}'),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                if (f['tarifJournalierFcfa'] != null)
                  PartnerChip(
                      icone: Icons.payments_outlined,
                      texte:
                          '${formatFcfa(jInt(f['tarifJournalierFcfa']))} / jour'),
                if (f['effectif'] != null)
                  PartnerChip(
                      icone: Icons.groups_outlined,
                      texte: 'Effectif ${f['effectif']}'),
              ]),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  ouvrirConversation(context, ref,
                      destinataireId: id, titre: nom);
                },
                icon: const Icon(Icons.chat_bubble_outline, size: 18),
                label: const Text('Écrire'),
              ),
            ],
          ),
        ),
      );
    } catch (e) {
      if (mounted) afficherErreur(context, errorMessage(e));
    }
  }
}

class _Materiaux extends ConsumerStatefulWidget {
  const _Materiaux();

  @override
  ConsumerState<_Materiaux> createState() => _MateriauxState();
}

class _MateriauxState extends ConsumerState<_Materiaux> {
  final _q = TextEditingController();
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _produits = [];

  @override
  void initState() {
    super.initState();
    _charger();
  }

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _charger() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final liste =
          await ref.read(btpServiceProvider).materiaux(q: _q.text.trim());
      if (!mounted) return;
      setState(() {
        _produits = liste;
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

  Future<void> _demanderPrix(Map<String, dynamic> p) async {
    final quantite = TextEditingController();
    final lieu = TextEditingController();
    final message = TextEditingController();
    final envoye = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
            20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${p['nom'] ?? ''}',
                style:
                    const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
            const SizedBox(height: 12),
            TextField(
              controller: quantite,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                  labelText: 'Quantité (${p['unite'] ?? 'unité'})',
                  border: const OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: lieu,
              decoration: const InputDecoration(
                  labelText: 'Lieu de livraison', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: message,
              maxLines: 3,
              decoration: const InputDecoration(
                  labelText: 'Message (facultatif)',
                  border: OutlineInputBorder()),
            ),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Envoyer la demande')),
          ],
        ),
      ),
    );
    final q = int.tryParse(quantite.text.trim()) ?? 0;
    final l = lieu.text.trim();
    final m = message.text.trim();
    quantite.dispose();
    lieu.dispose();
    message.dispose();
    if (envoye != true || !mounted) return;
    if (q <= 0 || l.isEmpty) {
      afficherAvertissement(
          context, 'Quantité et lieu de livraison sont obligatoires.');
      return;
    }
    try {
      final conv =
          await ref.read(btpServiceProvider).demandePrix('${p['id']}', {
        'quantite': q,
        'lieu': l,
        if (m.isNotEmpty) 'message': m,
      });
      if (!mounted) return;
      afficherSucces(context, 'Demande envoyée au fournisseur.');
      Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ConversationScreen(
          conversationId: '${conv['id']}',
          titre: '${p['fournisseurNom'] ?? 'Fournisseur'}',
        ),
      ));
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
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: _q,
            onSubmitted: (_) => _charger(),
            decoration: InputDecoration(
              hintText: 'Ciment, fer, bois…',
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: Colors.white,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
          const SizedBox(height: 12),
          if (_error != null)
            PartnerErrorBanner(message: _error!, onRetry: _charger),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else if (_produits.isEmpty)
            const PartnerEmptyState(
                message: 'Aucun produit ne correspond.',
                icon: Icons.inventory_2_outlined),
          for (final p in _produits)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: PartnerCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text('${p['nom'] ?? ''}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w700, fontSize: 15)),
                        ),
                        Text(
                            '${formatFcfa(jInt(p['prixUnitaireFcfa']))} / ${p['unite'] ?? ''}',
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryBlue)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${p['fournisseurNom'] ?? ''}',
                        style: const TextStyle(
                            color: Color(0xFF64748B), fontSize: 12)),
                    if ('${p['zonesLivraison'] ?? ''}'.isNotEmpty)
                      Text('Livraison : ${p['zonesLivraison']}',
                          style: const TextStyle(
                              color: Color(0xFF64748B), fontSize: 12)),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.tonal(
                        onPressed: p['disponible'] == false
                            ? null
                            : () => _demanderPrix(p),
                        child: Text(p['disponible'] == false
                            ? 'En rupture'
                            : 'Demander un prix'),
                      ),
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
