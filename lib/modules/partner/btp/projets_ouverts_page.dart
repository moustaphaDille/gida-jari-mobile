import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gida_jari_mobile/app/theme/app_colors.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/core/utils/json_utils.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/modules/partner/btp/btp_screens.dart';
import 'package:gida_jari_mobile/modules/partner/btp/devis_screens.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';

/// Onglet « Projets » : projets créés par les clients (ouverts) et appels d'offres.
class BtpProjetsTab extends StatelessWidget {
  const BtpProjetsTab({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const TabBar(
            labelColor: AppColors.primaryBlue,
            indicatorColor: AppColors.primaryBlue,
            tabs: [Tab(text: 'Projets ouverts'), Tab(text: 'Appels d’offres')],
          ),
          const Expanded(
            child: TabBarView(
                children: [BtpProjetsOuvertsPage(), BtpAppelsOffresPage()]),
          ),
        ],
      ),
    );
  }
}

/// Projets publiés par les clients, sans prestataire : répondre par un devis (comme le web).
class BtpProjetsOuvertsPage extends ConsumerStatefulWidget {
  const BtpProjetsOuvertsPage({super.key});

  @override
  ConsumerState<BtpProjetsOuvertsPage> createState() =>
      _BtpProjetsOuvertsPageState();
}

class _BtpProjetsOuvertsPageState extends ConsumerState<BtpProjetsOuvertsPage> {
  final _recherche = TextEditingController();
  String _q = '';
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _projets = [];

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
      final liste = await ref.read(btpServiceProvider).projetsOuverts();
      if (!mounted) return;
      setState(() {
        _projets = liste;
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
    final filtres = _projets.where((p) {
      if (_q.isEmpty) return true;
      final texte =
          '${p['titre'] ?? ''} ${p['localisation'] ?? ''} ${p['typeProjet'] ?? ''} ${p['description'] ?? ''}'
              .toLowerCase();
      return texte.contains(_q);
    }).toList();
    return RefreshIndicator(
      onRefresh: _charger,
      child: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: TextField(
              controller: _recherche,
              onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Rechercher : type de travaux, zone…',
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
                message: 'Aucun projet ouvert pour le moment.',
                icon: Icons.folder_open_outlined),
          for (final p in filtres)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: PartnerCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${p['titre'] ?? 'Projet'}',
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, fontSize: 16)),
                    const SizedBox(height: 8),
                    Wrap(spacing: 8, runSpacing: 8, children: [
                      if ('${p['typeProjet'] ?? ''}'.isNotEmpty)
                        PartnerChip(
                            icone: Icons.layers_outlined,
                            texte: '${p['typeProjet']}'),
                      if ('${p['localisation'] ?? ''}'.isNotEmpty)
                        PartnerChip(
                            icone: Icons.place_outlined,
                            texte: '${p['localisation']}'),
                      if (p['budgetEstimeFcfa'] != null)
                        PartnerChip(
                            icone: Icons.payments_outlined,
                            texte:
                                'Budget ${formatFcfa(jInt(p['budgetEstimeFcfa']))}'),
                    ]),
                    if ('${p['description'] ?? ''}'.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text('${p['description']}',
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              color: Color(0xFF475569), height: 1.4)),
                    ],
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).push<bool>(
                          MaterialPageRoute(
                              builder: (_) => DevisFormScreen(
                                  projetPreselectionne: '${p['id']}')),
                        ),
                        icon: const Icon(Icons.description_outlined, size: 18),
                        label: const Text('Répondre par un devis'),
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
