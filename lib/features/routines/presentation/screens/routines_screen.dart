import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/app_tab_screen_shell.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';

class RoutinesScreen extends StatelessWidget {
  const RoutinesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AppTabScreenShell(
      currentIndex: 2,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBackButton(context),
          const SizedBox(height: 24),
          Text(
            'Bench Press History',
            style: AppTypography.displayLg.copyWith(
              color: AppColors.onBackground,
            ),
          ),
          const SizedBox(height: 32),
          _buildProgressSection(),
          const SizedBox(height: 32),
          _buildSessionsList(),
        ],
      ),
    );
  }

  Widget _buildBackButton(BuildContext context) {
    return Row(
      children: [
        InkWell(
          onTap: () => context.go('/routines'),
          child: const Icon(
            Icons.arrow_back,
            color: AppColors.primary,
            size: 16,
          ),
        ),
        const SizedBox(width: 8),
        InkWell(
          onTap: () => context.go('/routines'),
          child: Text(
            'BACK TO EXERCISES',
            style: AppTypography.labelBold.copyWith(
              color: AppColors.primary,
              letterSpacing: 1.5,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildProgressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Progress',
              style: AppTypography.headlineMd.copyWith(
                color: AppColors.onBackground,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
              child: Text(
                '1RM Est: 105kg',
                style: AppTypography.labelBold.copyWith(
                  color: AppColors.primary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Container(
          height: 240,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceContainer,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
          ),
          child: Column(
            children: [
              Expanded(
                child: CustomPaint(
                  painter: _LineChartPainter(),
                  child: Container(),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Sep 12',
                    style: AppTypography.labelBold.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    'Sep 28',
                    style: AppTypography.labelBold.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    'Oct 10',
                    style: AppTypography.labelBold.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    'Oct 24',
                    style: AppTypography.labelBold.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSessionsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Past Sessions',
          style: AppTypography.headlineMd.copyWith(
            color: AppColors.onBackground,
          ),
        ),
        const SizedBox(height: 16),
        _buildSessionCard(
          'Oct',
          '24',
          '3 sets',
          '85kg x 5, 85kg x 5, 80kg x 8',
          true,
        ),
        const SizedBox(height: 12),
        _buildSessionCard(
          'Oct',
          '17',
          '3 sets',
          '82.5kg x 6, 82.5kg x 5, 80kg x 6',
          false,
        ),
        const SizedBox(height: 12),
        _buildSessionCard(
          'Oct',
          '10',
          '4 sets',
          '80kg x 8, 80kg x 7, 80kg x 6, 75kg x 8',
          false,
        ),
        const SizedBox(height: 12),
        Opacity(
          opacity: 0.8,
          child: _buildSessionCard(
            'Oct',
            '03',
            '3 sets',
            '80kg x 5, 80kg x 5, 80kg x 5',
            false,
            isFaded: true,
          ),
        ),
      ],
    );
  }

  Widget _buildSessionCard(
    String month,
    String day,
    String sets,
    String details,
    bool isLatest, {
    bool isFaded = false,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  month.toUpperCase(),
                  style: AppTypography.labelBold.copyWith(
                    color: AppColors.onSurfaceVariant,
                    fontSize: 10,
                  ),
                ),
                Text(
                  day,
                  style: AppTypography.statLg.copyWith(
                    color: isLatest
                        ? AppColors.primary
                        : (isFaded
                              ? AppColors.onSurfaceVariant
                              : AppColors.onBackground),
                    fontSize: 20,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  sets,
                  style: AppTypography.bodyLg.copyWith(
                    color: isFaded
                        ? AppColors.onSurfaceVariant
                        : AppColors.onBackground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  details,
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant),
        ],
      ),
    );
  }
}

class _LineChartPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final path = Path();
    path.moveTo(0, size.height * 0.9);
    path.quadraticBezierTo(
      size.width * 0.1,
      size.height * 0.8,
      size.width * 0.2,
      size.height * 0.75,
    );
    path.quadraticBezierTo(
      size.width * 0.4,
      size.height * 0.55,
      size.width * 0.6,
      size.height * 0.5,
    );
    path.quadraticBezierTo(
      size.width * 0.8,
      size.height * 0.3,
      size.width,
      size.height * 0.2,
    );

    canvas.drawPath(path, paint);

    final pointPaint = Paint()
      ..color = AppColors.background
      ..style = PaintingStyle.fill;

    final borderPaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    void drawPoint(Offset offset, {bool fillPrimary = false}) {
      if (fillPrimary) {
        canvas.drawCircle(offset, 4, Paint()..color = AppColors.primary);
      } else {
        canvas.drawCircle(offset, 4, pointPaint);
        canvas.drawCircle(offset, 4, borderPaint);
      }
    }

    drawPoint(Offset(0, size.height * 0.9));
    drawPoint(Offset(size.width * 0.2, size.height * 0.75));
    drawPoint(Offset(size.width * 0.4, size.height * 0.55));
    drawPoint(Offset(size.width * 0.6, size.height * 0.5));
    drawPoint(Offset(size.width * 0.8, size.height * 0.3));
    drawPoint(Offset(size.width, size.height * 0.2), fillPrimary: true);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
