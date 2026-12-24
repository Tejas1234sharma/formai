import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/entities/auth_user.dart';
import '../providers/auth_providers.dart';

/// Compact account & cloud sync card shown at the top of the Profile tab.
class AccountSyncCard extends ConsumerWidget {
  const AccountSyncCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(authUserProvider);
    final syncSnapshot = ref.watch(syncControllerProvider);
    final isGuest = ref.watch(guestModeProvider);
    final user = userAsync.value;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    if (user == null) {
      return Card(
        key: const ValueKey('profile-auth-logged-out'),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.cardPadding),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: colorScheme.surfaceContainerHighest,
                    foregroundColor: colorScheme.onSurfaceVariant,
                    child: const Icon(Icons.cloud_off_outlined),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isGuest ? 'Guest mode' : 'Offline mode',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Workouts save locally. Sign in anytime to back up.',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.s16),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  key: const ValueKey('profile-sign-in-button'),
                  onPressed: () => context.pushNamed(AppRoutes.loginName),
                  child: const Text('Sign in to sync'),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final (statusColor, statusIcon) = switch (syncSnapshot.status) {
      SyncStatus.synced => (AppColors.success, Icons.cloud_done_outlined),
      SyncStatus.pending => (AppColors.warning, Icons.cloud_upload_outlined),
      SyncStatus.offline => (
        colorScheme.onSurfaceVariant,
        Icons.cloud_off_outlined,
      ),
    };

    return Card(
      key: const ValueKey('profile-auth-logged-in'),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHigh,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.person_outline,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.email,
                        key: const ValueKey('profile-user-email'),
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(statusIcon, size: 14, color: statusColor),
                          const SizedBox(width: 4),
                          Text(
                            syncSnapshot.isSyncing
                                ? 'Syncing...'
                                : syncSnapshot.status.label,
                            key: const ValueKey('profile-sync-status'),
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (syncSnapshot.pendingCount > 0) ...[
                            const SizedBox(width: 6),
                            Text(
                              '(${syncSnapshot.pendingCount} pending)',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Sync now',
                  onPressed: syncSnapshot.isSyncing
                      ? null
                      : () => unawaited(
                          ref.read(syncControllerProvider.notifier).syncNow(),
                        ),
                  icon: const Icon(Icons.sync),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.s16),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                key: const ValueKey('profile-sign-out-button'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                ),
                onPressed: () async {
                  await ref.read(authRepositoryProvider).signOut();
                  ref.read(guestModeProvider.notifier).exitGuestMode();
                  await ref.read(syncControllerProvider.notifier).syncNow();
                  if (context.mounted) {
                    context.goNamed(AppRoutes.loginName);
                  }
                },
                icon: const Icon(Icons.logout, size: 18),
                label: const Text('Sign out'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
