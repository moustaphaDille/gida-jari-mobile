import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_theme.dart';
import '../../core/network/api_exception.dart';
import '../../features/partner/providers/partner_providers.dart';
import '../../features/partner/services/partner_services.dart' show urlComplete;
import '../../features/profile/models/user_profile_data.dart';
import '../../features/profile/providers/profile_provider.dart';
import '../../shared/models/user_profile.dart';
import '../../shared/widgets/app_snackbar.dart';
import '../../shared/widgets/partner_actions.dart';

/// Une section = un titre + des lignes de champs.
/// Une ligne avec 2 champs s'affiche côte à côte.
class _Section {
  const _Section(this.title, this.rows);
  final String title;
  final List<List<String>> rows;
}

class CompleteProfileScreen extends ConsumerStatefulWidget {
  const CompleteProfileScreen({super.key});

  @override
  ConsumerState<CompleteProfileScreen> createState() =>
      _CompleteProfileScreenState();
}

class _CompleteProfileScreenState extends ConsumerState<CompleteProfileScreen> {
  final Map<String, TextEditingController> _controllers = {};
  final Map<String, String> _initialValues = {};
  bool _uploadingPhoto = false;

  // Source unique : les champs de chaque type viennent d'ici.
  static const _sections = <ProfileType, List<_Section>>{
    ProfileType.client: [
      _Section('Identité', [
        ['nom', 'prenom'],
      ]),
      _Section('Détails', [
        ['adresse'],
        ['typeClient'],
      ]),
    ],
    ProfileType.artisan: [
      _Section('Identité', [
        ['nom', 'prenom'],
      ]),
      _Section('Activité', [
        ['corpsDeMetier'],
        ['zoneIntervention'],
        ['tarifJournalierFcfa', 'disponibilite'],
      ]),
    ],
    ProfileType.architecteIngenieur: [
      _Section('Identité', [
        ['nom', 'prenom'],
      ]),
      _Section('Professionnel', [
        ['specialite'],
        ['numeroOrdre'],
        ['agrementMinisteriel'],
      ]),
      _Section('Avancé', [
        ['grilleTarifaireJson'],
      ]),
    ],
    ProfileType.entrepriseBtp: [
      _Section('Entreprise', [
        ['nomCommercial'],
        ['nif', 'rccm'],
        ['domaineActivite'],
        ['effectif'],
      ]),
    ],
    ProfileType.fournisseurMateriaux: [
      _Section('Boutique', [
        ['nomBoutique'],
        ['nif'],
        ['categories'],
        ['zonesLivraison'],
        ['fraisLivraisonFcfa'],
      ]),
    ],
    ProfileType.ongInstitution: [
      _Section('Organisation', [
        ['raisonSociale'],
        ['nifOuRccm'],
        ['typeOrganisation'],
        ['statutLegal'],
        ['oddCible'],
        ['logoUrl'],
      ]),
    ],
  };

  static const _commonSection = _Section('Localisation', [
    ['ville', 'quartier'],
    ['paysResidence'],
  ]);
  static const _commonFields = ['ville', 'quartier', 'paysResidence'];
  static const _numericFields = {
    'tarifJournalierFcfa',
    'effectif',
    'fraisLivraisonFcfa',
  };

  static const _labels = <String, String>{
    'prenom': 'Prénom',
    'specialite': 'Spécialité',
    'agrementMinisteriel': 'Agrément ministériel',
    'corpsDeMetier': 'Corps de métier',
    'zoneIntervention': "Zone d'intervention",
    'tarifJournalierFcfa': 'Tarif / jour (FCFA)',
    'fraisLivraisonFcfa': 'Frais de livraison (FCFA)',
    'grilleTarifaireJson': 'Grille tarifaire (JSON)',
    'nif': 'NIF',
    'rccm': 'RCCM',
    'paysResidence': 'Pays de résidence',
  };

  bool _supportsCommonProfile(ProfileType type) => switch (type) {
        ProfileType.client ||
        ProfileType.artisan ||
        ProfileType.architecteIngenieur ||
        ProfileType.entrepriseBtp ||
        ProfileType.fournisseurMateriaux =>
          true,
        _ => false,
      };

  List<_Section> _sectionsFor(ProfileType type) => [
        ...(_sections[type] ?? const <_Section>[]),
        if (_supportsCommonProfile(type)) _commonSection,
      ];

  /// Champs "spécifiques" du type (sans les champs communs).
  List<String> _fieldsFor(ProfileType type) => [
        for (final s in _sections[type] ?? const <_Section>[])
          for (final row in s.rows) ...row,
      ];

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _label(String value) {
    final custom = _labels[value];
    if (custom != null) return custom;
    return value
        .replaceAllMapped(RegExp(r'([A-Z])'), (m) => ' ${m[1]}')
        .replaceAll('Fcfa', 'FCFA')
        .replaceFirst(value[0], value[0].toUpperCase());
  }

  Future<void> _submit(ProfileType type) async {
    final body = <String, dynamic>{};
    final commonBody = <String, dynamic>{};
    String? expertTariffGridJson;
    for (final field in _fieldsFor(type)) {
      final value = _controllers[field]?.text.trim() ?? '';
      if (value.isEmpty && value == (_initialValues[field] ?? '')) continue;
      if (value.isEmpty && _numericFields.contains(field)) continue;
      if (field == 'grilleTarifaireJson') {
        expertTariffGridJson = value;
        continue;
      }
      if (_numericFields.contains(field)) {
        final number = int.tryParse(value);
        if (number == null) {
          AppSnackbar.warning(
              context, 'Valeur numérique invalide : ${_label(field)}.');
          return;
        }
        body[field] = number;
      } else {
        body[field] = value;
      }
    }
    if (_supportsCommonProfile(type)) {
      for (final field in _commonFields) {
        final value = _controllers[field]?.text.trim() ?? '';
        if (value.isNotEmpty || value != (_initialValues[field] ?? '')) {
          commonBody[field] = value;
        }
      }
      final photoUrl = _controllers['photoUrl']?.text.trim() ?? '';
      if (photoUrl.isNotEmpty ||
          photoUrl != (_initialValues['photoUrl'] ?? '')) {
        commonBody['photoUrl'] = photoUrl;
      }
    }
    if (body.isEmpty && commonBody.isEmpty && expertTariffGridJson == null) {
      AppSnackbar.warning(context, 'Renseignez au moins un champ.');
      return;
    }

    await ref.read(currentProfileProvider.notifier).complete(
          profileType: type,
          body: body,
          commonFields: commonBody,
          expertTariffGridJson: expertTariffGridJson,
        );
    if (!mounted) return;
    final result = ref.read(currentProfileProvider);
    if (result.hasError) {
      AppSnackbar.error(context, errorMessage(result.error!));
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider);
    final type = profile.whenOrNull(data: (d) => d.profileType);

    return Scaffold(
      appBar: AppBar(title: const Text('Compléter mon profil')),
      body: profile.when(
        // Garde le formulaire affiché pendant l'enregistrement
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => Center(child: Text(errorMessage(error))),
        data: (data) {
          final type = data.profileType;
          if (type == null) {
            return const Center(child: Text('Type de profil inconnu.'));
          }
          return _buildForm(type, data);
        },
      ),
      bottomNavigationBar: type == null
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.md,
                  AppSpacing.sm,
                  AppSpacing.md,
                  AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    top: BorderSide(
                      color: Theme.of(context).colorScheme.outlineVariant,
                    ),
                  ),
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: profile.isLoading ? null : () => _submit(type),
                    child: profile.isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Enregistrer'),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildForm(ProfileType type, UserProfileData data) {
    final sections = _sectionsFor(type);
    final hasPhoto = _supportsCommonProfile(type);

    // On crée tous les controllers d'abord pour pouvoir calculer la progression.
    final progressFields = <String>[
      for (final s in sections)
        for (final row in s.rows) ...row,
    ];
    for (final f in progressFields) {
      _controllerFor(f, data);
    }
    if (hasPhoto) _controllerFor('photoUrl', data);
    final tracked = [
      for (final f in progressFields) _controllers[f]!,
      if (hasPhoto) _controllers['photoUrl']!,
    ];

    return ListView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        if (hasPhoto) ...[
          _photoHeader(data),
          const SizedBox(height: AppSpacing.lg),
        ],
        _progress(tracked),
        for (final section in sections) ...[
          _sectionTitle(section.title),
          for (final row in section.rows) ...[
            _fieldRow(row, data),
            const SizedBox(height: AppSpacing.md),
          ],
        ],
      ],
    );
  }

  Widget _progress(List<TextEditingController> controllers) {
    final scheme = Theme.of(context).colorScheme;
    // Se reconstruit uniquement quand un champ change.
    return ListenableBuilder(
      listenable: Listenable.merge(controllers),
      builder: (context, _) {
        final filled =
            controllers.where((c) => c.text.trim().isNotEmpty).length;
        final total = controllers.length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Profil complété',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
                Text(
                  '$filled / $total',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : filled / total,
                minHeight: 4,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
      child: Text(
        title,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
      ),
    );
  }

  Widget _fieldRow(List<String> row, UserProfileData data) {
    if (row.length == 1) return _textField(row.first, data);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < row.length; i++) ...[
          if (i > 0) const SizedBox(width: AppSpacing.sm),
          Expanded(child: _textField(row[i], data)),
        ],
      ],
    );
  }

  Widget _textField(String field, UserProfileData data) {
    final isJson = field == 'grilleTarifaireJson';
    return TextField(
      controller: _controllerFor(field, data),
      keyboardType: field.contains('Fcfa') || field == 'effectif'
          ? TextInputType.number
          : isJson
              ? TextInputType.multiline
              : TextInputType.text,
      textCapitalization:
          isJson ? TextCapitalization.none : TextCapitalization.sentences,
      minLines: isJson ? 4 : 1,
      maxLines: isJson ? 6 : 1,
      decoration: InputDecoration(
        labelText: _label(field),
        alignLabelWithHint: isJson,
      ),
    );
  }

  Widget _photoHeader(UserProfileData data) {
    final controller = _controllerFor('photoUrl', data);
    final photoUrl = controller.text.trim();
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: _uploadingPhoto ? null : () => _onPhotoTap(controller),
            child: Stack(
              children: [
                CircleAvatar(
                  radius: 44,
                  backgroundColor: scheme.primaryContainer,
                  foregroundImage: photoUrl.isEmpty
                      ? null
                      : NetworkImage(urlComplete(photoUrl)),
                  // Si l'image ne charge pas, on retombe sur l'icône (child)
                  onForegroundImageError: photoUrl.isEmpty ? null : (_, __) {},
                  child: _uploadingPhoto
                      ? const CircularProgressIndicator(strokeWidth: 2)
                      : Icon(
                          Icons.person_outline_rounded,
                          size: 40,
                          color: scheme.onPrimaryContainer,
                        ),
                ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 14,
                    backgroundColor: scheme.surface,
                    child: Icon(
                      Icons.photo_camera_outlined,
                      size: 16,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            photoUrl.isEmpty ? 'Ajouter une photo' : 'Changer la photo',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }

  Future<void> _onPhotoTap(TextEditingController controller) async {
    // Pas de photo : on ouvre directement la galerie.
    if (controller.text.trim().isEmpty) {
      await _uploadProfilePhoto();
      return;
    }
    // Sinon, petit menu : changer ou retirer.
    final action = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Changer la photo'),
              onTap: () => Navigator.pop(context, 'change'),
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Retirer la photo'),
              onTap: () => Navigator.pop(context, 'remove'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'change') {
      await _uploadProfilePhoto();
    } else if (action == 'remove') {
      setState(controller.clear);
    }
  }

  TextEditingController _controllerFor(String field, UserProfileData data) {
    return _controllers.putIfAbsent(field, () {
      final value = data.values[field]?.toString() ?? '';
      _initialValues[field] = value;
      return TextEditingController(text: value);
    });
  }

  Future<void> _uploadProfilePhoto() async {
    final path = await choisirPhoto();
    if (path == null) return;
    setState(() => _uploadingPhoto = true);
    try {
      final url = await ref.read(fichierServiceProvider).televerser(path);
      if (!mounted) return;
      _controllers['photoUrl']?.text = url;
      setState(() {});
    } catch (error) {
      if (mounted) AppSnackbar.error(context, errorMessage(error));
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }
}
