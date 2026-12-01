import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/database_provider.dart';
import '../../../core/notifications/notification_service.dart';
import '../../../core/theme/app_colors.dart';
import 'auth_controller.dart';

String? _profilePhotoUrl(Map<String, dynamic>? meta) {
  if (meta == null) return null;
  final avatar = meta['avatar_url'] as String?;
  final picture = meta['picture'] as String?;
  return avatar?.isNotEmpty == true
      ? avatar
      : (picture?.isNotEmpty == true ? picture : null);
}

class TickrAppBar extends ConsumerWidget implements PreferredSizeWidget {
  const TickrAppBar({super.key, this.actions = const []});

  final List<Widget> actions;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final user = auth.valueOrNull?.session?.user;
    final rawMeta = user?.userMetadata;
    final meta = rawMeta != null ? Map<String, dynamic>.from(rawMeta) : null;
    final photoUrl = _profilePhotoUrl(meta);
    return AppBar(
      title: Row(
        children: [
          _AppBarAvatar(photoUrl: photoUrl),
          const SizedBox(width: 10),
          const Text('Tickr'),
        ],
      ),
      actions: [
        ...actions,
        IconButton(
          tooltip: 'Sign out',
          onPressed: () async {
            await signOutFromApp(
              isar: ref.read(isarProvider),
              notificationService: ref.read(notificationServiceProvider),
            );
          },
          icon: const Icon(Icons.logout_rounded),
        ),
      ],
    );
  }
}

class _AppBarAvatar extends StatelessWidget {
  const _AppBarAvatar({required this.photoUrl});

  final String? photoUrl;

  @override
  Widget build(BuildContext context) {
    const radius = 20.0;
    const size = radius * 2;
    final url = photoUrl;
    if (url == null || url.isEmpty) {
      return CircleAvatar(
        radius: radius,
        backgroundColor: AppColors.primary.withValues(alpha: 0.15),
        child: const Icon(
          Icons.person_rounded,
          size: 36,
          color: AppColors.primary,
        ),
      );
    }
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.primary.withValues(alpha: 0.15),
      child: ClipOval(
        child: Image.network(
          url,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const Icon(
            Icons.person_rounded,
            size: 20,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}
