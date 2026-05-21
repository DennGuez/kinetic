import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/app_bottom_nav_bar.dart';
import '../../../../core/presentation/widgets/app_top_nav_bar.dart';
import '../../../../core/providers/session_provider.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final avatarUrl = user?.userMetadata?['avatar_url'] as String?;
    final name =
        user?.userMetadata?['full_name'] as String? ?? user?.email ?? 'Guest User';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const AppTopNavBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Settings',
                      style: AppTypography.displayLg.copyWith(
                        color: AppColors.onBackground,
                      ),
                    ),
                    const SizedBox(height: 32),
                    const _SectionHeader('PROFILE'),
                    _ProfileSection(avatarUrl: avatarUrl, name: name),
                    const SizedBox(height: 24),
                    const _SectionHeader('PREFERENCES'),
                    const _PreferencesSection(),
                    const SizedBox(height: 24),
                    const _SectionHeader('ABOUT'),
                    _AboutSection(
                      onSignOut: () async {
                        await ref.read(sessionControllerProvider).signOut();
                        if (context.mounted) {
                          context.go('/welcome');
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),
            const AppBottomNavBar(currentIndex: 3),
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;

  const _SectionHeader(this.title);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 12, bottom: 8),
      child: Text(
        title,
        style: AppTypography.labelBold.copyWith(
          color: AppColors.onSurfaceVariant,
          letterSpacing: 1.5,
        ),
      ),
    );
  }
}

class _ProfileSection extends StatelessWidget {
  final String? avatarUrl;
  final String name;

  const _ProfileSection({
    required this.avatarUrl,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Row(
        children: [
          if (avatarUrl != null)
            CircleAvatar(
              radius: 32,
              backgroundImage: NetworkImage(avatarUrl!),
              backgroundColor: AppColors.surfaceContainerHigh,
            )
          else
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 2),
                color: AppColors.surfaceContainerHigh,
              ),
              child: const Icon(
                Icons.person,
                size: 32,
                color: AppColors.onSurfaceVariant,
              ),
            ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: AppTypography.displayLg.copyWith(
                    fontSize: 24,
                    color: AppColors.onBackground,
                  ),
                ),
                Text(
                  'Authenticated user',
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PreferencesSection extends StatelessWidget {
  const _PreferencesSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: const Column(
        children: [
          _SettingsTile(
            icon: Icons.scale,
            title: 'Weight Units',
            subtitle: 'UI only for now',
          ),
          _SettingsTile(
            icon: Icons.dark_mode,
            title: 'Appearance',
            subtitle: 'Dark mode enabled',
            showBottomBorder: false,
          ),
        ],
      ),
    );
  }
}

class _AboutSection extends StatelessWidget {
  final Future<void> Function() onSignOut;

  const _AboutSection({required this.onSignOut});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          const _SettingsTile(
            icon: Icons.info,
            title: 'Version',
            subtitle: '0.1.0+1',
          ),
          InkWell(
            onTap: onSignOut,
            child: const _SettingsTile(
              icon: Icons.logout,
              title: 'Sign Out',
              titleColor: AppColors.error,
              iconColor: AppColors.error,
              showBottomBorder: false,
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool showBottomBorder;
  final Color? titleColor;
  final Color? iconColor;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.showBottomBorder = true,
    this.titleColor,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: showBottomBorder
            ? const Border(
                bottom: BorderSide(color: Colors.white10),
              )
            : null,
      ),
      child: Row(
        children: [
          Icon(icon, color: iconColor ?? AppColors.onSurfaceVariant),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyLg.copyWith(
                    color: titleColor ?? AppColors.onBackground,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    subtitle!,
                    style: AppTypography.bodySm.copyWith(
                      color: AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
