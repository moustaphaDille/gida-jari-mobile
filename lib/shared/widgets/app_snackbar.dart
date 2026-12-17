import 'package:flutter/material.dart';
import 'package:top_snackbar_flutter/top_snack_bar.dart';

import '../../app/theme/app_colors.dart';

enum AppSnackbarType { success, error, warning, info }

class AppSnackbar {
  AppSnackbar._();

  static void show(
    BuildContext context,
    String message, {
    AppSnackbarType type = AppSnackbarType.info,
  }) {
    if (!context.mounted) return;

    final (color, icon) = switch (type) {
      AppSnackbarType.success => (
          AppColors.successGreen,
          Icons.check_circle_rounded
        ),
      AppSnackbarType.error => (AppColors.errorRed, Icons.error_rounded),
      AppSnackbarType.warning => (
          AppColors.warningOrange,
          Icons.warning_amber_rounded
        ),
      AppSnackbarType.info => (AppColors.primaryBlue, Icons.info_rounded),
    };

    showTopSnackBar(
      Overlay.of(context),
      SafeArea(
        child: Material(
          color: Colors.transparent,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 16),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x29000000),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.surfaceWhite),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: AppColors.surfaceWhite,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      dismissType: DismissType.onTap,
      animationDuration: const Duration(milliseconds: 500),
      reverseAnimationDuration: const Duration(milliseconds: 300),
      displayDuration: const Duration(seconds: 3),
    );
  }

  static void success(BuildContext context, String message) =>
      show(context, message, type: AppSnackbarType.success);

  static void error(BuildContext context, String message) =>
      show(context, message, type: AppSnackbarType.error);

  static void warning(BuildContext context, String message) =>
      show(context, message, type: AppSnackbarType.warning);

  static void info(BuildContext context, String message) =>
      show(context, message, type: AppSnackbarType.info);
}
