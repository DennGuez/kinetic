import 'package:flutter/material.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';

class WelcomeHero extends StatelessWidget {
  const WelcomeHero({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Asymmetric Header
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              'ELITE',
              style: AppTypography.displayLg.copyWith(
                fontSize: 64,
                height: 1.0,
                letterSpacing: -2,
              ),
            ),
            const SizedBox(width: 12),
            // Visual Punctuation (Inline Image/Chip)
            Container(
              width: 48,
              height: 48,
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: AppColors.primary,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.bolt_rounded,
                color: Colors.black,
                size: 32,
              ),
            ),
          ],
        ),
        Text(
          'TRAINING.',
          style: AppTypography.displayLg.copyWith(
            fontSize: 64,
            height: 1.0,
            letterSpacing: -2,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'DEFINED.',
          style: AppTypography.displayLg.copyWith(
            fontSize: 48,
            height: 1.0,
            color: AppColors.primary,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 32),
        // Sub-headline
        Padding(
          padding: const EdgeInsets.only(right: 40),
          child: Text(
            'The technical standard for precision progress tracking and elite performance.',
            style: AppTypography.bodyLg.copyWith(
              color: Colors.white.withValues(alpha: 0.6),
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}
