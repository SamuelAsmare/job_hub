import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/router/route_names.dart';
import '../providers/notification_provider.dart';

class NotificationIndicator extends ConsumerWidget {
  const NotificationIndicator({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items =
        ref.watch(liveNotificationsProvider).asData?.value ?? const [];
    final unread = items.where((item) => !item.isRead).length;
    final colors = Theme.of(context).colorScheme;
    return IconButton(
      tooltip: unread == 0 ? 'Notifications' : 'Notifications, $unread unread',
      onPressed: () => context.push(RouteNames.notifications),
      icon: Badge(
        isLabelVisible: unread > 0,
        label: Text(unread > 99 ? '99+' : '$unread'),
        backgroundColor: colors.error,
        textColor: colors.onError,
        child: Icon(
          unread > 0 ? Icons.notifications_active : Icons.notifications_outlined,
          color: unread > 0 ? colors.primary : null,
        ),
      ),
    );
  }
}
