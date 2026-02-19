import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_provider.dart';
import '../../utils/app_theme.dart';
import '../../widgets/custom_button.dart';

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<AppProvider>(context);
    
    // Calculate statistics
    final totalOrders = provider.orders.length;
    final totalRevenue = provider.orders.fold<double>(
      0,
      (sum, order) => sum + order.totalAmount,
    );
    final avgOrderValue = totalOrders > 0 ? totalRevenue / totalOrders : 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Reports & Analytics'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.paddingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Overview Cards
            const Text(
              'Overview',
              style: AppTheme.heading3,
            ),
            const SizedBox(height: 16),

            _buildOverviewCard(
              'Total Orders',
              totalOrders.toString(),
              Icons.shopping_bag,
              AppTheme.primaryColor,
              '+12% from last month',
            ),
            const SizedBox(height: 12),

            _buildOverviewCard(
              'Total Revenue',
              '₹${totalRevenue.toStringAsFixed(2)}',
              Icons.currency_rupee,
              AppTheme.successColor,
              '+18% from last month',
            ),
            const SizedBox(height: 12),

            _buildOverviewCard(
              'Average Order Value',
              '₹${avgOrderValue.toStringAsFixed(2)}',
              Icons.trending_up,
              AppTheme.secondaryColor,
              '+5% from last month',
            ),

            const SizedBox(height: 32),

            // Popular Items
            const Text(
              'Popular Items',
              style: AppTheme.heading3,
            ),
            const SizedBox(height: 16),

            ...provider.menuItems.map((item) {
              final itemOrders = provider.orders
                  .where((order) => order.item.id == item.id)
                  .length;
              final percentage = totalOrders > 0 
                  ? (itemOrders / totalOrders * 100) 
                  : 0;
              
              return _buildPopularItemCard(
                item.name,
                item.emoji,
                itemOrders,
                percentage.toDouble(),
              );
            }).toList(),

            const SizedBox(height: 32),

            // Report Actions
            const Text(
              'Generate Reports',
              style: AppTheme.heading3,
            ),
            const SizedBox(height: 16),

            _buildReportActionCard(
              context,
              'Daily Report',
              'View today\'s orders and revenue',
              Icons.today,
              AppTheme.primaryColor,
            ),
            const SizedBox(height: 12),

            _buildReportActionCard(
              context,
              'Weekly Report',
              'Last 7 days performance',
              Icons.date_range,
              AppTheme.secondaryColor,
            ),
            const SizedBox(height: 12),

            _buildReportActionCard(
              context,
              'Monthly Report',
              'Complete month analysis',
              Icons.calendar_month,
              AppTheme.successColor,
            ),
            const SizedBox(height: 12),

            _buildReportActionCard(
              context,
              'Custom Report',
              'Select date range',
              Icons.insert_chart,
              AppTheme.warningColor,
            ),

            const SizedBox(height: 32),

            // Export Options
            const Text(
              'Export Data',
              style: AppTheme.heading3,
            ),
            const SizedBox(height: 16),

            Row(
              children: [
                Expanded(
                  child: CustomButton(
                    text: 'Export CSV',
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('CSV export will be available'),
                        ),
                      );
                    },
                    icon: Icons.download,
                    backgroundColor: AppTheme.primaryColor,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: CustomButton(
                    text: 'Export PDF',
                    onPressed: () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('PDF export will be available'),
                        ),
                      );
                    },
                    icon: Icons.picture_as_pdf,
                    backgroundColor: AppTheme.errorColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewCard(
    String title,
    String value,
    IconData icon,
    Color color,
    String trend,
  ) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTheme.bodySmall,
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  trend,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.successColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPopularItemCard(
    String name,
    String emoji,
    int orders,
    double percentage,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(AppTheme.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 28)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: AppTheme.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      '$orders orders',
                      style: AppTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              Text(
                '${percentage.toStringAsFixed(1)}%',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: percentage / 100,
              minHeight: 8,
              backgroundColor: AppTheme.primaryColor.withOpacity(0.1),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppTheme.primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReportActionCard(
    BuildContext context,
    String title,
    String description,
    IconData icon,
    Color color,
  ) {
    return InkWell(
      onTap: () {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$title generation will be available')),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(AppTheme.paddingMedium),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTheme.bodyMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    description,
                    style: AppTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: AppTheme.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}