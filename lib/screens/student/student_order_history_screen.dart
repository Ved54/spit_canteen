import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../utils/app_theme.dart';
import '../../services/student_order_service.dart';

class StudentOrderHistoryScreen extends StatefulWidget {
  const StudentOrderHistoryScreen({super.key});

  @override
  State<StudentOrderHistoryScreen> createState() => _StudentOrderHistoryScreenState();
}

class _StudentOrderHistoryScreenState extends State<StudentOrderHistoryScreen> {
  List<Map<String, dynamic>> _pastOrders = [];
  bool _isLoading = true;
  String _filterStatus = 'all'; // all, pending, prepared, delivered, completed

  @override
  void initState() {
    super.initState();
    _loadPastOrders();
  }

  Future<void> _loadPastOrders() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final pastOrders = await StudentOrderService.getPastOrders();
      if (!mounted) return;

      setState(() {
        _pastOrders = pastOrders;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading past orders: $e');
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredOrders {
    if (_filterStatus == 'all') {
      return _pastOrders;
    }
    return _pastOrders.where((order) {
      String status = (order['status'] ?? '').toString().toLowerCase();
      return status == _filterStatus;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order History'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // Filter Chips
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.paddingLarge,
              vertical: AppTheme.paddingMedium,
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('All', 'all'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Pending', 'pending'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Prepared', 'prepared'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Delivered', 'delivered'),
                  const SizedBox(width: 8),
                  _buildFilterChip('Completed', 'completed'),
                ],
              ),
            ),
          ),

          // Orders List
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _pastOrders.isEmpty
                ? _buildEmptyState()
                : _filteredOrders.isEmpty
                ? _buildNoResultsForFilter()
                : RefreshIndicator(
              onRefresh: _loadPastOrders,
              child: ListView.builder(
                padding: const EdgeInsets.all(AppTheme.paddingLarge),
                itemCount: _filteredOrders.length,
                itemBuilder: (context, index) {
                  return _buildOrderCard(_filteredOrders[index]);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _filterStatus == value;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() {
          _filterStatus = value;
        });
      },
      backgroundColor: Colors.grey[200],
      selectedColor: AppTheme.primaryColor.withOpacity(0.2),
      checkmarkColor: AppTheme.primaryColor,
      labelStyle: TextStyle(
        color: isSelected ? AppTheme.primaryColor : AppTheme.textPrimary,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    // Extract order details
    String itemName = 'Unknown Item';
    String emoji = '🍽️';
    String tokenNumber = 'N/A';
    String status = 'pending';
    String deliveryDate = '';
    int quantity = 1;
    double price = 0.0;

    try {
      // Get menu item details
      Map<String, dynamic>? menuItem;

      if (order['menu_item'] != null) {
        menuItem = order['menu_item'] as Map<String, dynamic>?;
      } else if (order['menuItem'] != null) {
        menuItem = order['menuItem'] as Map<String, dynamic>?;
      } else if (order['MenuItem'] != null) {
        menuItem = order['MenuItem'] as Map<String, dynamic>?;
      }

      if (menuItem != null) {
        itemName = menuItem['name']?.toString() ?? 'Unknown Item';
        emoji = menuItem['emoji']?.toString() ?? '🍽️';

        // Get price
        if (menuItem['price'] != null) {
          if (menuItem['price'] is String) {
            price = double.tryParse(menuItem['price']) ?? 0.0;
          } else if (menuItem['price'] is int) {
            price = (menuItem['price'] as int).toDouble();
          } else if (menuItem['price'] is double) {
            price = menuItem['price'];
          }
        }
      }

      // Try alternate field names
      if (itemName == 'Unknown Item') {
        itemName = order['item_name']?.toString() ??
            order['itemName']?.toString() ??
            order['menu_name']?.toString() ??
            'Unknown Item';
      }

      if (emoji == '🍽️') {
        emoji = order['item_emoji']?.toString() ??
            order['emoji']?.toString() ??
            '🍽️';
      }

      tokenNumber = order['token_number']?.toString() ??
          order['tokenNumber']?.toString() ??
          'N/A';
      status = (order['status']?.toString() ?? 'pending').toLowerCase();
      quantity = order['quantity'] as int? ?? 1;

      String dateStr = order['delivery_date']?.toString() ??
          order['deliveryDate']?.toString() ?? '';
      if (dateStr.isNotEmpty) {
        DateTime date = DateTime.parse(dateStr);
        deliveryDate = DateFormat('dd MMM yyyy').format(date);
      }
    } catch (e) {
      print('Error parsing order: $e');
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
        border: Border.all(
          color: AppTheme.dividerColor.withOpacity(0.5),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTheme.paddingMedium),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Emoji
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: Center(
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                ),
                const SizedBox(width: 12),

                // Order Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        itemName,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Icon(
                            Icons.confirmation_number,
                            size: 14,
                            color: AppTheme.textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Token: $tokenNumber',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppTheme.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Status Chip
                _buildStatusChip(status),
              ],
            ),
          ),

          // Divider
          Container(
            height: 1,
            margin: const EdgeInsets.symmetric(horizontal: AppTheme.paddingMedium),
            color: AppTheme.dividerColor,
          ),

          // Additional Info
          Padding(
            padding: const EdgeInsets.all(AppTheme.paddingMedium),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 16,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      deliveryDate.isNotEmpty ? deliveryDate : 'N/A',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(
                      Icons.shopping_bag,
                      size: 16,
                      color: AppTheme.textSecondary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      'Qty: $quantity',
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ],
                ),
                if (price > 0)
                  Text(
                    '₹${(price * quantity).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    String text;

    switch (status.toLowerCase()) {
      case 'pending':
        color = AppTheme.warningColor;
        text = 'Pending';
        break;
      case 'prepared':
        color = AppTheme.primaryColor;
        text = 'Prepared';
        break;
      case 'delivered':
        color = AppTheme.successColor;
        text = 'Delivered';
        break;
      case 'completed':
        color = AppTheme.successColor;
        text = 'Completed';
        break;
      default:
        color = AppTheme.textSecondary;
        text = status;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.paddingLarge),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No Order History',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'You haven\'t placed any orders yet.\nStart ordering to see your history!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: const Text('Go Back'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultsForFilter() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTheme.paddingLarge),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.filter_list_off,
              size: 60,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No ${_filterStatus.toUpperCase()} Orders',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try selecting a different filter',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }
}