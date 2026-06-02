import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/notifications/notifications_repository.dart';
import '../../../../core/providers/notifications_provider.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';

class NotificationsInboxScreen extends ConsumerWidget {
  const NotificationsInboxScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inboxAsync = ref.watch(notificationsInboxProvider);
    final repository = ref.read(notificationsRepositoryProvider);

    return Scaffold(
      backgroundColor: AppColors.surfaceContainerLowest,
      appBar: AppBar(
        backgroundColor: AppColors.topBarBackground,
        elevation: 0,
        title: Text(
          'Notifications',
          style: AppTypography.headlineMd.copyWith(
            color: AppColors.onBackground,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => repository.clearAll(),
            child: Text(
              'Clear',
              style: AppTypography.labelBold.copyWith(
                color: AppColors.primaryFixed,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: inboxAsync.when(
          data: (items) {
            if (items.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No notifications yet.',
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ),
              );
            }

            final today = <NotificationsInboxItem>[];
            final earlier = <NotificationsInboxItem>[];
            final now = DateTime.now();
            for (final item in items) {
              final isToday =
                  item.createdAt.year == now.year &&
                  item.createdAt.month == now.month &&
                  item.createdAt.day == now.day;
              (isToday ? today : earlier).add(item);
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              children: [
                if (today.isNotEmpty) ...[
                  _SectionHeader(title: 'Today'),
                  const SizedBox(height: 8),
                  for (final item in today) ...[
                    _InboxTile(
                      item: item,
                      onTap: () => _openItem(context, ref, item),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
                if (earlier.isNotEmpty) ...[
                  _SectionHeader(title: 'Earlier'),
                  const SizedBox(height: 8),
                  for (final item in earlier) ...[
                    _InboxTile(
                      item: item,
                      onTap: () => _openItem(context, ref, item),
                    ),
                    const SizedBox(height: 12),
                  ],
                ],
              ],
            );
          },
          loading: () => const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
          error: (error, stackTrace) => Center(
            child: Text(
              'Error loading notifications: $error',
              style: AppTypography.bodySm.copyWith(color: AppColors.error),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openItem(
    BuildContext context,
    WidgetRef ref,
    NotificationsInboxItem item,
  ) async {
    await ref.read(notificationsRepositoryProvider).markRead(item.id);
    if (!context.mounted) {
      return;
    }
    if (item.payloadJson != null) {
      final payload = jsonDecode(item.payloadJson!) as Map<String, dynamic>;
      if (payload['routine_day_id'] != null) {
        context.go('/home');
        return;
      }
    }
    context.go('/home');
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: AppTypography.labelBold.copyWith(
        color: AppColors.onSurfaceVariant,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _InboxTile extends StatelessWidget {
  const _InboxTile({required this.item, required this.onTap});

  final NotificationsInboxItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: item.isUnread
              ? AppColors.surfaceContainerHigh
              : AppColors.surfaceContainer,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: item.isUnread
                ? AppColors.primaryFixed.withValues(alpha: 0.35)
                : AppColors.outlineVariant.withValues(alpha: 0.22),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 10,
              height: 10,
              margin: const EdgeInsets.only(top: 6),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: item.isUnread
                    ? AppColors.primaryFixed
                    : AppColors.outlineVariant,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    style: AppTypography.labelBold.copyWith(
                      color: AppColors.onBackground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.body,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _formatTimestamp(item.createdAt),
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.surfaceTint,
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

  String _formatTimestamp(DateTime value) {
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}
