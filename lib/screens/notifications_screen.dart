import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/notification_provider.dart';
import '../providers/config_provider.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final config = Provider.of<ConfigProvider>(context);
    final notificationProvider = Provider.of<NotificationProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notificaciones'),
        backgroundColor: config.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          if (notificationProvider.unreadCount > 0)
            TextButton(
              onPressed: () => notificationProvider.markAllAsRead(),
              child: const Text('Leer todas', style: TextStyle(color: Colors.white)),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => notificationProvider.fetchNotifications(),
        child: notificationProvider.isLoading && notificationProvider.notifications.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : notificationProvider.notifications.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.notifications_off_outlined, size: 64, color: Colors.grey),
                        SizedBox(height: 16),
                        Text('No tienes notificaciones', style: TextStyle(color: Colors.grey)),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: notificationProvider.notifications.length,
                    itemBuilder: (context, index) {
                      final n = notificationProvider.notifications[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: n.isRead ? Colors.grey[200] : config.primaryColor.withOpacity(0.1),
                          child: Icon(
                            _getIcon(n.type),
                            color: n.isRead ? Colors.grey : config.primaryColor,
                          ),
                        ),
                        title: Text(
                          n.title,
                          style: TextStyle(
                            fontWeight: n.isRead ? FontWeight.normal : FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(n.message),
                            const SizedBox(height: 4),
                            Text(
                              '${n.createdAt.day}/${n.createdAt.month}/${n.createdAt.year} ${n.createdAt.hour}:${n.createdAt.minute.toString().padLeft(2, '0')}',
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                          ],
                        ),
                        trailing: !n.isRead
                            ? IconButton(
                                icon: const Icon(Icons.mark_email_read_outlined),
                                onPressed: () => notificationProvider.markAsRead(n.id),
                                tooltip: 'Marcar como leída',
                              )
                            : null,
                        onTap: () {
                          if (!n.isRead) notificationProvider.markAsRead(n.id);
                          // Optional: Navigate to appointment details if appointment_id exists
                        },
                      );
                    },
                  ),
      ),
    );
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'new_appointment':
        return Icons.calendar_today;
      case 'assignment':
        return Icons.assignment_ind;
      case 'status_change':
        return Icons.info_outline;
      default:
        return Icons.notifications;
    }
  }
}
