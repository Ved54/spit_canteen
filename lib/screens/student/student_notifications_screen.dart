import 'package:flutter/material.dart';
import '../../utils/app_theme.dart';

class StudentNotificationsScreen extends StatelessWidget {
  const StudentNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Static notification data
    final notifications = [
      {
        'title': 'Order Confirmed',
        'message': 'Your order #TKN001 has been confirmed for today',
        'time': '2 hours ago',
        'icon': Icons.check_circle,
        'color': AppTheme.successColor,
        'isRead': false,
      },
      {
        'title': 'Order Prepared',
        'message': 'Your order is ready for collection',
        'time': '5 hours ago',
        'icon': Icons.restaurant,
        'color': AppTheme.primaryColor,
        'isRead': false,
      },
      {
        'title': 'Payment Reminder',
        'message': 'Please pay at the counter when collecting your order',
        'time': '1 day ago',
        'icon': Icons.payment,
        'color': AppTheme.warningColor,
        'isRead': true,
      },
      {
        'title': 'New Menu Item',
        'message': 'Premium Thali is now available!',
        'time': '2 days ago',
        'icon': Icons.new_releases,
        'color': AppTheme.secondaryColor,
        'isRead': true,
      },
      {
        'title': 'Order Delivered',
        'message': 'Your order #TKN003 has been delivered successfully',
        'time': '3 days ago',
        'icon': Icons.delivery_dining,
        'color': AppTheme.successColor,
        'isRead': true,
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('All notifications marked as read')),
              );
            },
            child: const Text(
              'Mark all read',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
      body: notifications.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.notifications_off_outlined,
                    size: 80,
                    color: AppTheme.textSecondary,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No notifications',
                    style: AppTheme.bodyLarge,
                  ),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(AppTheme.paddingLarge),
              itemCount: notifications.length,
              itemBuilder: (context, index) {
                final notification = notifications[index];
                return _buildNotificationCard(
                  notification['title'] as String,
                  notification['message'] as String,
                  notification['time'] as String,
                  notification['icon'] as IconData,
                  notification['color'] as Color,
                  notification['isRead'] as bool,
                );
              },
            ),
    );
  }

  Widget _buildNotificationCard(
    String title,
    String message,
    String time,
    IconData icon,
    Color color,
    bool isRead,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isRead ? Colors.white : color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
        border: Border.all(
          color: isRead
              ? AppTheme.dividerColor.withOpacity(0.5)
              : color.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.paddingMedium),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 24),
            ),
            const SizedBox(width: 12),
            // Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: AppTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: isRead
                                ? AppTheme.textPrimary
                                : AppTheme.textPrimary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (!isRead) ...[
                        const SizedBox(width: 8),
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    message,
                    style: AppTheme.bodySmall.copyWith(
                      fontSize: 13,
                      height: 1.4,
                    ),
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time,
                        size: 12,
                        color: AppTheme.textSecondary.withOpacity(0.7),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        time,
                        style: AppTheme.bodySmall.copyWith(
                          fontSize: 12,
                          color: AppTheme.textSecondary.withOpacity(0.7),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}