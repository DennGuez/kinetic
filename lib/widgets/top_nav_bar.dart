import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../features/auth/providers/auth_provider.dart';

class TopNavBar extends ConsumerWidget implements PreferredSizeWidget {
  const TopNavBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final avatarUrl = user?.userMetadata?['avatar_url'] as String?;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.topBarBackground,
        border: Border(
          bottom: BorderSide(
            color: Colors.white10,
            width: 1.0,
          ),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20.0),
      child: SafeArea(
        bottom: false,
        child: SizedBox(
          height: 64.0, // h-16
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'KINETIC',
                style: AppTypography.headlineMd.copyWith(
                  fontFamily: 'Lexend',
                  fontWeight: FontWeight.w900,
                  fontSize: 22,
                  letterSpacing: 2.0,
                  color: AppColors.primary,
                ),
              ),
              Row(
                children: [
                  if (avatarUrl != null) ...[
                    CircleAvatar(
                      radius: 16,
                      backgroundImage: NetworkImage(avatarUrl),
                      backgroundColor: AppColors.surfaceContainerHigh,
                    ),
                    const SizedBox(width: 12),
                  ],
                  IconButton(
                    onPressed: () {},
                    icon: const Icon(Icons.notifications),
                    color: Colors.grey[400],
                    splashRadius: 20,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Size get preferredSize => const Size.fromHeight(64.0);
}
