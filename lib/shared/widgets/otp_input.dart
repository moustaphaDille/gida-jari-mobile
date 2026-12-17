import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../app/theme/app_colors.dart';

/// Code à 6 chiffres.
///
/// Un seul champ de saisie (invisible) couvre les six cases : la saisie est
/// fiable sur mobile comme sur le web, et les cases affichent les chiffres
/// au fur et à mesure. Toucher une case ouvre le clavier.
class OtpInput extends StatefulWidget {
  /// Appelé quand les 6 chiffres sont saisis.
  final void Function(String code) onCompleted;

  /// Appelé à chaque frappe, avec le code partiel.
  final ValueChanged<String>? onChanged;

  final bool hasError;

  const OtpInput({
    super.key,
    required this.onCompleted,
    this.onChanged,
    this.hasError = false,
  });

  @override
  State<OtpInput> createState() => _OtpInputState();
}

class _OtpInputState extends State<OtpInput>
    with SingleTickerProviderStateMixin {
  static const _longueur = 6;

  final TextEditingController _controller = TextEditingController();
  final FocusNode _focus = FocusNode();
  late AnimationController _shakeController;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _focus.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void didUpdateWidget(covariant OtpInput oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.hasError && !oldWidget.hasError) {
      _shakeController.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _onTextChanged(String valeur) {
    // Chiffres seulement, 6 au maximum.
    var code = valeur.replaceAll(RegExp(r'[^0-9]'), '');
    if (code.length > _longueur) code = code.substring(0, _longueur);
    if (code != _controller.text) {
      _controller.value = TextEditingValue(
        text: code,
        selection: TextSelection.collapsed(offset: code.length),
      );
    }
    setState(() {});
    widget.onChanged?.call(code);
    if (code.length == _longueur) {
      _focus.unfocus();
      widget.onCompleted(code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final chiffres = _controller.text;
    final indexActif =
        chiffres.length < _longueur ? chiffres.length : _longueur - 1;

    return AnimatedBuilder(
      animation: _shakeController,
      builder: (context, child) {
        final t = _shakeController.value;
        final offset =
            t == 0 ? 0.0 : (8 * (1 - t)) * ((t * 20).floor() % 2 == 0 ? 1 : -1);
        return Transform.translate(offset: Offset(offset, 0), child: child);
      },
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _focus.requestFocus(),
        child: Stack(
          alignment: Alignment.center,
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                const espace = 8.0;
                final largeur = (constraints.maxWidth - espace * 5) / 6;
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(_longueur, (i) {
                    final caractere = i < chiffres.length ? chiffres[i] : '';
                    final actif = _focus.hasFocus && i == indexActif;
                    final bordure = widget.hasError
                        ? AppColors.errorRed
                        : actif
                            ? AppColors.primaryBlue
                            : AppColors.borderNeutral;
                    return Container(
                      width: largeur,
                      height: 56,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: bordure,
                          width: actif ? 2.5 : 2,
                        ),
                      ),
                      child: Text(
                        caractere,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    );
                  }),
                );
              },
            ),
            // Champ réel : transparent, par-dessus les cases, il reçoit la saisie.
            Positioned.fill(
              child: TextField(
                controller: _controller,
                focusNode: _focus,
                keyboardType: TextInputType.number,
                autofillHints: const [AutofillHints.oneTimeCode],
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(_longueur),
                ],
                showCursor: false,
                cursorColor: Colors.transparent,
                style: const TextStyle(color: Colors.transparent, fontSize: 1),
                decoration: const InputDecoration(
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  counterText: '',
                  contentPadding: EdgeInsets.zero,
                ),
                onChanged: _onTextChanged,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
