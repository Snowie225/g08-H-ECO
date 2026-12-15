import 'package:flutter/material.dart';

import '../app/app_colors.dart';

class MensagemComBotao extends StatelessWidget {
  final IconData icone;
  final String mensagem;
  final String? textoBotao;
  final VoidCallback? onPressed;

  const MensagemComBotao({
    super.key,
    required this.icone,
    required this.mensagem,
    this.textoBotao,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icone, size: 48, color: AppColors.textSecondary),
            const SizedBox(height: 16),
            Text(
              mensagem,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 16,
              ),
            ),
            if (textoBotao != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(
                onPressed: onPressed,
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.primary),
                ),
                child: Text(textoBotao!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
