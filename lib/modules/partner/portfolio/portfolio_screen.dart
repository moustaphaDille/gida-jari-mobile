import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/features/partner/services/partner_services.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_actions.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';

/// Portfolio : réalisations photographiées, visibles par les clients (comme le web).
class PortfolioPage extends ConsumerStatefulWidget {
  const PortfolioPage({super.key});

  @override
  ConsumerState<PortfolioPage> createState() => _PortfolioPageState();
}

class _PortfolioPageState extends ConsumerState<PortfolioPage> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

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
      final liste = await ref.read(portfolioServiceProvider).monPortfolio();
      if (!mounted) return;
      setState(() {
        _items = liste;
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

  Future<void> _ajouter() async {
    final ajoute = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _PortfolioFormSheet(),
    );
    if (!mounted || ajoute != true) return;
    await _charger();
  }

  Future<void> _supprimer(Map<String, dynamic> item) async {
    try {
      await ref.read(portfolioServiceProvider).supprimer('${item['id']}');
      if (!mounted) return;
      afficherSucces(context, 'Réalisation retirée.');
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
          title: const Text('Portfolio'),
          backgroundColor: Colors.white,
          elevation: 0),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        onPressed: _ajouter,
        icon: const Icon(Icons.add),
        label: const Text('Ajouter'),
      ),
      body: RefreshIndicator(
        onRefresh: _charger,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
          children: [
            const PartnerPageHeader(
              titre: 'Portfolio',
              sousTitre:
                  'Vos réalisations, visibles par les clients qui vous consultent.',
            ),
            if (_error != null)
              PartnerErrorBanner(message: _error!, onRetry: _charger),
            if (_loading)
              const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()))
            else if (_items.isEmpty)
              const PartnerEmptyState(
                  message: 'Aucune réalisation',
                  icon: Icons.photo_library_outlined),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                for (final it in _items)
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: Image.network(
                              urlComplete('${it['photoUrl'] ?? ''}'),
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) =>
                                  const Icon(Icons.broken_image_outlined)),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 8, 4, 8),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text('${it['titre'] ?? ''}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600)),
                              ),
                              IconButton(
                                visualDensity: VisualDensity.compact,
                                onPressed: () => _supprimer(it),
                                icon: const Icon(Icons.delete_outline,
                                    color: AppColors.errorRed, size: 20),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PortfolioFormSheet extends ConsumerStatefulWidget {
  const _PortfolioFormSheet();

  @override
  ConsumerState<_PortfolioFormSheet> createState() =>
      _PortfolioFormSheetState();
}

class _PortfolioFormSheetState extends ConsumerState<_PortfolioFormSheet> {
  final _titre = TextEditingController();
  final _description = TextEditingController();
  String _photo = '';
  bool _televersementEnCours = false;
  bool _enregistrementEnCours = false;

  @override
  void dispose() {
    _titre.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _televerserPhoto() async {
    setState(() => _televersementEnCours = true);
    try {
      final chemin = await choisirPhoto();
      if (chemin == null || !mounted) return;
      final url = await ref.read(fichierServiceProvider).televerser(chemin);
      if (!mounted) return;
      if (url.isEmpty) {
        afficherErreur(
          context,
          'Le serveur n’a pas retourné le lien de la photo. Réessayez.',
        );
        return;
      }
      setState(() => _photo = url);
      afficherSucces(context, 'Photo ajoutée au portfolio.');
    } catch (e) {
      if (mounted) afficherErreur(context, errorMessage(e));
    } finally {
      if (mounted) setState(() => _televersementEnCours = false);
    }
  }

  Future<void> _enregistrer() async {
    if (_titre.text.trim().isEmpty || _photo.isEmpty) {
      afficherAvertissement(context, 'Titre et photo sont obligatoires.');
      return;
    }
    setState(() => _enregistrementEnCours = true);
    try {
      await ref.read(portfolioServiceProvider).ajouter(
            titre: _titre.text.trim(),
            description: _description.text.trim(),
            photoUrl: _photo,
          );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _enregistrementEnCours = false);
      afficherErreur(context, errorMessage(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Ajouter une réalisation',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
            ),
            const SizedBox(height: 4),
            const Text(
              'Présentez un projet accompli avec une photo et quelques détails.',
              style: TextStyle(color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titre,
              decoration: const InputDecoration(
                labelText: 'Titre',
                hintText: 'Ex. : Rénovation d’une école',
                prefixIcon: Icon(Icons.title),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Décrivez brièvement la réalisation.',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _televersementEnCours || _enregistrementEnCours
                  ? null
                  : _televerserPhoto,
              icon: _televersementEnCours
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.photo_outlined, size: 18),
              label: Text(
                _televersementEnCours
                    ? 'Envoi de la photo…'
                    : _photo.isEmpty
                        ? 'Choisir la photo'
                        : 'Photo ajoutée',
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _enregistrementEnCours || _televersementEnCours
                  ? null
                  : _enregistrer,
              child: Text(
                _enregistrementEnCours ? 'Ajout en cours…' : 'Ajouter',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
