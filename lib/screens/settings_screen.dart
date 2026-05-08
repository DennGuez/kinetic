import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import '../widgets/top_nav_bar.dart';
import '../widgets/bottom_nav_bar.dart';
import '../features/auth/providers/auth_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            const TopNavBar(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Settings', style: AppTypography.displayLg.copyWith(color: AppColors.onBackground)),
                    const SizedBox(height: 32),
                    _buildSectionHeader('PROFILE'),
                    _buildProfileSection(ref),
                    const SizedBox(height: 24),
                    _buildSectionHeader('PREFERENCES'),
                    _buildPreferencesSection(),
                    const SizedBox(height: 24),
                    _buildSectionHeader('DATA MANAGEMENT'),
                    _buildDataManagementSection(),
                    const SizedBox(height: 24),
                    _buildSectionHeader('ABOUT'),
                    _buildAboutSection(context, ref),
                  ],
                ),
              ),
            ),
            const BottomNavBar(currentIndex: 3),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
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

  Widget _buildProfileSection(WidgetRef ref) {
    final user = ref.watch(currentUserProvider);
    final avatarUrl = user?.userMetadata?['avatar_url'] as String?;
    final name = user?.userMetadata?['full_name'] as String? ?? user?.email ?? 'Guest User';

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
              backgroundImage: NetworkImage(avatarUrl),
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
              child: const Icon(Icons.person, size: 32, color: AppColors.onSurfaceVariant),
            ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppTypography.displayLg.copyWith(fontSize: 24, color: AppColors.onBackground)),
                Text('Pro Member', style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant)),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: AppColors.primary),
            onPressed: () {},
          )
        ],
      ),
    );
  }

  Widget _buildPreferencesSection() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          _buildSettingsTile(
            icon: Icons.scale,
            title: 'Weight Units',
            trailing: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: AppColors.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text('kg', style: AppTypography.labelBold.copyWith(color: AppColors.onPrimary)),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                    child: Text('lb', style: AppTypography.labelBold.copyWith(color: AppColors.onSurfaceVariant)),
                  ),
                ],
              ),
            ),
            showBottomBorder: true,
          ),
          _buildSettingsTile(
            icon: Icons.dark_mode,
            title: 'Appearance',
            subtitle: 'Dark mode enabled',
            trailing: Switch(
              value: true,
              onChanged: (val) {},
              activeThumbColor: AppColors.primary,
              activeTrackColor: AppColors.surfaceTint,
            ),
            showBottomBorder: false,
          ),
        ],
      ),
    );
  }

  Widget _buildDataManagementSection() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: _buildSettingsTile(
        icon: Icons.delete_forever,
        title: 'Reset All Data',
        subtitle: 'Clear entire workout history',
        iconColor: AppColors.error,
        titleColor: AppColors.error,
        subtitleColor: AppColors.error.withValues(alpha: 0.7),
        showBottomBorder: false,
      ),
    );
  }

  Widget _buildAboutSection(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          _buildSettingsTile(
            icon: Icons.info,
            title: 'Version',
            trailing: Text('2.4.1 (Build 8492)', style: AppTypography.bodySm.copyWith(color: AppColors.onSurfaceVariant)),
            showBottomBorder: true,
          ),
          _buildSettingsTile(
            icon: Icons.description,
            title: 'Terms of Service',
            showBottomBorder: true,
          ),
          _buildSettingsTile(
            icon: Icons.privacy_tip,
            title: 'Privacy Policy',
            showBottomBorder: true,
          ),
          InkWell(
            onTap: () async {
              await ref.read(authServiceProvider).signOut();
              if (context.mounted) {
                context.go('/welcome');
              }
            },
            child: _buildSettingsTile(
              icon: Icons.logout,
              title: 'Sign Out',
              iconColor: AppColors.error,
              titleColor: AppColors.error,
              showBottomBorder: false,
              trailing: const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Widget? trailing,
    Color? iconColor,
    Color? titleColor,
    Color? subtitleColor,
    required bool showBottomBorder,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: showBottomBorder
            ? Border(bottom: BorderSide(color: Colors.white.withValues(alpha: 0.05)))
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
                Text(title, style: AppTypography.bodyLg.copyWith(color: titleColor ?? AppColors.onBackground)),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppTypography.bodySm.copyWith(color: subtitleColor ?? AppColors.onSurfaceVariant)),
                ]
              ],
            ),
          ),
          trailing ?? Icon(Icons.chevron_right, color: AppColors.onSurfaceVariant.withValues(alpha: 0.5)),
        ],
      ),
    );
  }
}
