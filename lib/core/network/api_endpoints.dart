import '../../shared/models/user_profile.dart';

class ApiEndpoints {
  static const baseUrl = 'https://gida-backend-lav2.onrender.com';

  static const sendOtp = '/api/auth/send-otp';
  static const verifyOtp = '/api/auth/verify-otp';
  static const register = '/api/auth/register';
  static const login = '/api/auth/login';
  static const refresh = '/api/auth/refresh';
  static const changePassword = '/api/auth/change-password';
  static const clientProjects = '/api/clients/projets';
  static const openProjects = '/api/projets/ouverts';
  static const prestataires = '/api/prestataires';
  static const openConversation = '/api/messagerie/conversations';
  static const conversations = '/api/messagerie/conversations';

  static String prestataire(String id) => '/api/prestataires/$id';

  static String publishClientProject(String projectId) =>
      '/api/clients/projets/$projectId/publier';

  static String withdrawClientProject(String projectId) =>
      '/api/clients/projets/$projectId/retirer';

  static String project(String projectId) => '/api/projets/$projectId';

  // Compte connecté (nom, badges, score, notifications non lues...) — comme le web
  static const compteMoi = '/api/compte/moi';
  static const notifications = '/api/compte/notifications';
  static const notificationsLues = '/api/compte/notifications/lues';
  static const profilCommun = '/api/compte/profil-commun';
  static const grilleTarifaireExpert = '/api/experts/grille-tarifaire';

  // Client : devis, jalons, propositions d'études
  static String devisDuProjet(String projectId) =>
      '/api/devis/projet/$projectId';
  static String accepterDevis(String devisId) => '/api/devis/$devisId/accepter';
  static String refuserDevis(String devisId) => '/api/devis/$devisId/refuser';
  static String validerJalon(String jalonId) =>
      '/api/clients/jalons/$jalonId/valider';
  static String rejeterJalon(String jalonId) =>
      '/api/clients/jalons/$jalonId/rejeter';
  static const clientPropositions = '/api/clients/propositions';
  static String deciderProposition(String id, String decision) =>
      '/api/clients/propositions/$id/$decision';

  // Professionnels (artisan, architecte/ingénieur)
  static const missions = '/api/missions';
  static const mesDevis = '/api/devis/mes-devis';
  static const mesPropositions = '/api/experts/propositions/mes-propositions';

  // à implémenter plus tard
  static const forgotPassword = '/api/auth/forgot-password';
  static const resetPassword = '/api/auth/reset-password';

  static String profilePath(ProfileType type, String id) {
    return switch (type) {
      ProfileType.client => '/api/clients/$id',
      ProfileType.artisan => '/api/artisans/$id',
      ProfileType.architecteIngenieur => '/api/experts/$id',
      ProfileType.entrepriseBtp => '/api/entreprises-btp/$id',
      ProfileType.fournisseurMateriaux => '/api/fournisseurs/$id',
      ProfileType.ongInstitution => '/api/ong-institutions/$id',
    };
  }

  static String completeProfilePath(ProfileType type) {
    return switch (type) {
      ProfileType.client => '/api/clients/complete-profile',
      ProfileType.artisan => '/api/artisans/complete-profile',
      ProfileType.architecteIngenieur => '/api/experts/complete-profile',
      ProfileType.entrepriseBtp => '/api/entreprises-btp/complete-profile',
      ProfileType.fournisseurMateriaux => '/api/fournisseurs/complete-profile',
      ProfileType.ongInstitution => '/api/ong-institutions/complete-profile',
    };
  }
}
