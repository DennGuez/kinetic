import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/presentation/widgets/app_tab_screen_shell.dart';
import '../../../../core/notifications/notifications_repository.dart';
import '../../../../core/providers/notifications_provider.dart';
import '../../../../core/providers/session_provider.dart';
import '../../../profile/presentation/providers/profile_providers.dart';
import '../../../routines/presentation/providers/routine_providers.dart';
import '../../../../theme/app_colors.dart';
import '../../../../theme/app_typography.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final notificationSettings = ref
        .watch(notificationSettingsProvider)
        .asData
        ?.value;
    final avatarUrl = profile?.avatarUrl;
    final name = profile?.resolvedName ?? 'Guest User';
    final membershipLabel = profile?.membershipLabel ?? 'Pro Member';

    return AppTabScreenShell(
      currentIndex: 3,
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
          _ProfileSection(
            avatarUrl: avatarUrl,
            name: name,
            membershipLabel: membershipLabel,
          ),
          const SizedBox(height: 24),
          const _SectionHeader('PREFERENCES'),
          const _PreferencesSection(),
          const SizedBox(height: 24),
          const _SectionHeader('NOTIFICATIONS'),
          _NotificationsSection(settings: notificationSettings),
          const SizedBox(height: 24),
          const _SectionHeader('DATA MANAGEMENT'),
          const _DataManagementSection(),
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
    );
  }
}

class _NotificationsSection extends ConsumerWidget {
  const _NotificationsSection({required this.settings});

  final NotificationSettingsModel? settings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repository = ref.read(notificationsRepositoryProvider);
    final scheduler = ref.read(reminderSchedulerProvider);
    final routine = ref.watch(activeRoutineProvider).asData?.value;

    Future<void> update({
      bool? notificationsEnabled,
      bool? restAlertsEnabled,
      bool? workoutRemindersEnabled,
    }) async {
      var permissionStatus = settings?.permissionStatus ?? 'unknown';
      final wantsNotifications =
          notificationsEnabled ?? settings?.notificationsEnabled ?? true;
      final wantsRest =
          restAlertsEnabled ?? settings?.restAlertsEnabled ?? true;
      final wantsWorkout =
          workoutRemindersEnabled ?? settings?.workoutRemindersEnabled ?? true;

      if ((wantsNotifications && wantsWorkout) ||
          (wantsNotifications && wantsRest)) {
        permissionStatus = await ref
            .read(localNotificationsServiceProvider)
            .requestPermissions();
      }

      await repository.updateSettings(
        notificationsEnabled: notificationsEnabled,
        restAlertsEnabled: restAlertsEnabled,
        workoutRemindersEnabled: workoutRemindersEnabled,
        permissionStatus: permissionStatus,
      );
      await scheduler.syncRoutineReminders(routine);
      await scheduler.syncInboxFromRoutine(routine);
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        children: [
          _SettingsTile(
            icon: Icons.notifications_active_outlined,
            title: 'Workout reminders',
            subtitle: settings?.permissionStatus == 'denied'
                ? 'Permission required'
                : 'Weekly reminders from your routine days',
            trailing: Switch(
              value: settings?.workoutRemindersEnabled ?? true,
              onChanged: (value) => update(workoutRemindersEnabled: value),
              activeThumbColor: AppColors.primary,
              activeTrackColor: AppColors.surfaceTint,
            ),
          ),
          _SettingsTile(
            icon: Icons.timer_outlined,
            title: 'Rest timer alerts',
            subtitle: 'Use vibration and local alerts when rest finishes',
            trailing: Switch(
              value: settings?.restAlertsEnabled ?? true,
              onChanged: (value) => update(restAlertsEnabled: value),
              activeThumbColor: AppColors.primary,
              activeTrackColor: AppColors.surfaceTint,
            ),
            showBottomBorder: false,
          ),
        ],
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
  final String membershipLabel;

  const _ProfileSection({
    required this.avatarUrl,
    required this.name,
    required this.membershipLabel,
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
                  membershipLabel,
                  style: AppTypography.bodySm.copyWith(
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(Icons.edit, color: AppColors.primary),
            onPressed: () {},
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
      child: Column(
        children: [
          _SettingsTile(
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
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceTint,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'kg',
                      style: AppTypography.labelBold.copyWith(
                        color: AppColors.onPrimary,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 6,
                    ),
                    child: Text(
                      'lb',
                      style: AppTypography.labelBold.copyWith(
                        color: AppColors.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          _SettingsTile(
            icon: Icons.dark_mode,
            title: 'Appearance',
            subtitle: 'Dark mode enabled',
            trailing: Switch(
              value: true,
              onChanged: (value) {},
              activeThumbColor: AppColors.primary,
              activeTrackColor: AppColors.surfaceTint,
            ),
            showBottomBorder: false,
          ),
        ],
      ),
    );
  }
}

class _DataManagementSection extends StatelessWidget {
  const _DataManagementSection();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: _SettingsTile(
        icon: Icons.delete_forever,
        title: 'Reset All Data',
        subtitle: 'Clear entire workout history',
        titleColor: AppColors.error,
        iconColor: AppColors.error,
        subtitleColor: AppColors.error.withValues(alpha: 0.7),
        showBottomBorder: false,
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
            trailing: Text(
              '2.4.1 (Build 8492)',
              style: TextStyle(color: AppColors.onSurfaceVariant),
            ),
          ),
          const _SettingsTile(
            icon: Icons.description,
            title: 'Terms of Service',
          ),
          const _SettingsTile(icon: Icons.privacy_tip, title: 'Privacy Policy'),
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
  final Color? subtitleColor;
  final Widget? trailing;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.showBottomBorder = true,
    this.titleColor,
    this.iconColor,
    this.subtitleColor,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: showBottomBorder
            ? const Border(bottom: BorderSide(color: Colors.white10))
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
                      color: subtitleColor ?? AppColors.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          trailing ??
              Icon(
                Icons.chevron_right,
                color: AppColors.onSurfaceVariant.withValues(alpha: 0.5),
              ),
        ],
      ),
    );
  }
}
