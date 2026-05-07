import 'package:flutter/material.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

enum DailyCardState { completed, current, pending }

class DailyCard extends StatefulWidget {
  final String dayName;
  final String workoutName;
  final DailyCardState state;

  const DailyCard({
    super.key,
    required this.dayName,
    required this.workoutName,
    required this.state,
  });

  @override
  State<DailyCard> createState() => _DailyCardState();
}

class _DailyCardState extends State<DailyCard> with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    );
    if (widget.state == DailyCardState.current) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(DailyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.state == DailyCardState.current) {
      _pulseController.repeat(reverse: true);
    } else {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    switch (widget.state) {
      case DailyCardState.completed:
        return _buildCompletedCard();
      case DailyCardState.current:
        return _buildCurrentCard();
      case DailyCardState.pending:
        return _buildPendingCard();
    }
  }

  Widget _buildCompletedCard() {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.1)),
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.primaryFixed.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check_circle,
              color: AppColors.primaryFixed,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.dayName.toUpperCase(),
                  style: AppTypography.labelBold.copyWith(
                    color: AppColors.surfaceTint,
                    letterSpacing: 0.05 * 12,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.workoutName,
                  style: AppTypography.headlineMd.copyWith(
                    fontSize: 20,
                    height: 24 / 20,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCurrentCard() {
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.primaryFixed.withValues(alpha: 0.4), width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surface,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.outlineVariant, width: 2),
            ),
            child: const Icon(
              Icons.radio_button_unchecked,
              color: AppColors.outlineVariant,
              size: 20,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      widget.dayName.toUpperCase(),
                      style: AppTypography.labelBold.copyWith(
                        color: AppColors.primaryFixed,
                        letterSpacing: 0.05 * 12,
                      ),
                    ),
                    const SizedBox(width: 8),
                    FadeTransition(
                      opacity: Tween<double>(begin: 0.4, end: 1.0).animate(_pulseController),
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primaryFixed,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  widget.workoutName,
                  style: AppTypography.headlineMd.copyWith(
                    fontSize: 20,
                    height: 24 / 20,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPendingCard() {
    return Opacity(
      opacity: 0.7,
      child: Container(
        constraints: const BoxConstraints(minHeight: 48),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppColors.surface,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.outline),
              ),
              child: const Icon(
                Icons.radio_button_unchecked,
                color: AppColors.outline,
                size: 20,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.dayName.toUpperCase(),
                    style: AppTypography.labelBold.copyWith(
                      color: AppColors.onSurfaceVariant,
                      letterSpacing: 0.05 * 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.workoutName,
                    style: AppTypography.headlineMd.copyWith(
                      fontSize: 20,
                      height: 24 / 20,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
