import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:file_picker/file_picker.dart';
import 'package:gida_jari_mobile/core/network/api_exception.dart';
import 'package:gida_jari_mobile/features/auth/providers/auth_providers.dart';
import 'package:gida_jari_mobile/features/partner/providers/partner_providers.dart';
import 'package:gida_jari_mobile/shared/widgets/partner_widgets.dart';
import 'package:gida_jari_mobile/modules/partner/messagerie/messagerie_screens.dart';
import 'package:image_picker/image_picker.dart';

/// Choisit une photo (galerie ou appareil photo). Renvoie le chemin local, ou null.
Future<String?> choisirPhoto({bool camera = false}) async {
  final f = await ImagePicker().pickImage(
    source: camera ? ImageSource.camera : ImageSource.gallery,
    imageQuality: 80,
    maxWidth: 1600,
  );
  return f?.path;
}

/// Choisit un justificatif accepté par le module KYC.
Future<String?> choisirDocumentKyc() async {
  final fichiers = await FilePicker.pickFiles(
    type: FileType.custom,
    allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
  );
  return fichiers.isEmpty ? null : fichiers.single.path;
}

/// Position GPS actuelle, ou null si la localisation est refusée ou désactivée (RG-25 : facultative).
Future<Position?> positionActuelle() async {
  if (!await Geolocator.isLocationServiceEnabled()) return null;
  var permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
  }
  if (permission == LocationPermission.denied ||
      permission == LocationPermission.deniedForever) {
    return null;
  }
  return Geolocator.getCurrentPosition(
    locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
  );
}

/// Ouvre (ou retrouve) la conversation avec un destinataire, comme le bouton « Écrire » du web.
Future<void> ouvrirConversation(
  BuildContext context,
  WidgetRef ref, {
  required String destinataireId,
  required String titre,
  String? projetId,
}) async {
  try {
    final conv = await ref.read(messagerieServiceProvider).ouvrir(
          destinataireId: destinataireId,
          projetId: projetId,
        );
    if (!context.mounted) return;
    Navigator.of(context).push(MaterialPageRoute(
      builder: (_) =>
          ConversationScreen(conversationId: '${conv['id']}', titre: titre),
    ));
  } catch (e) {
    if (!context.mounted) return;
    afficherErreur(context, errorMessage(e));
  }
}

/// Identifiant de l'utilisateur connecté (lu dans la session).
Future<String> monId(WidgetRef ref) async =>
    await ref.read(tokenStorageProvider).readUserId() ?? '';
