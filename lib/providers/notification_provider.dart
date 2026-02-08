import 'dart:async';
import 'package:flutter/material.dart';
import '../services/api_service.dart';
import '../models/notification_model.dart';

class NotificationProvider with ChangeNotifier {
  final ApiService _api = ApiService();
  List<AppNotification> _notifications = [];
  int _unreadCount = 0;
  bool _isLoading = false;
  Timer? _pollingTimer;

  List<AppNotification> get notifications => _notifications;
  int get unreadCount => _unreadCount;
  bool get isLoading => _isLoading;

  NotificationProvider() {
    startPolling();
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  void startPolling() {
    _pollingTimer?.cancel();
    // Fetch immediately
    fetchNotifications(silent: true);
    // Then every 60 seconds
    _pollingTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      fetchNotifications(silent: true);
    });
  }

  void stopPolling() {
    _pollingTimer?.cancel();
  }

  Future<void> fetchNotifications({bool silent = false}) async {
    if (!silent) {
      _isLoading = true;
      notifyListeners();
    }

    try {
      final response = await _api.get('notifications');
      
      final List<dynamic> list = response['notifications'];
      final int newUnreadCount = response['unread_count'];

      // Check for new notifications to trigger "Toasts" (optional, but requested)
      if (newUnreadCount > _unreadCount) {
         // Logic to shout "New Notification" could happen here or in UI
      }

      _notifications = list.map((n) => AppNotification.fromJson(n)).toList();
      _unreadCount = newUnreadCount;
      
      notifyListeners();
    } catch (e) {
      debugPrint('Error fetching notifications: $e');
    } finally {
      if (!silent) {
        _isLoading = false;
        notifyListeners();
      }
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      await _api.put('notifications/$id/read', {});
      // Update local state instead of refetching everything for smoothness
      final index = _notifications.indexWhere((n) => n.id == id);
      if (index != -1 && _notifications[index].readAt == null) {
        _notifications[index] = AppNotification(
          id: _notifications[index].id,
          title: _notifications[index].title,
          message: _notifications[index].message,
          type: _notifications[index].type,
          createdAt: _notifications[index].createdAt,
          readAt: DateTime.now(),
          data: _notifications[index].data,
        );
        _unreadCount--;
        notifyListeners();
      }
    } catch (e) {
      debugPrint('Error marking notification as read: $e');
    }
  }

  Future<void> markAllAsRead() async {
    try {
      await _api.put('notifications/read-all', {});
      _notifications = _notifications.map((n) {
        if (n.readAt == null) {
          return AppNotification(
            id: n.id,
            title: n.title,
            message: n.message,
            type: n.type,
            createdAt: n.createdAt,
            readAt: DateTime.now(),
            data: n.data,
          );
        }
        return n;
      }).toList();
      _unreadCount = 0;
      notifyListeners();
    } catch (e) {
      debugPrint('Error marking all notifications as read: $e');
    }
  }
}
