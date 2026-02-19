import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../utils/app_theme.dart';
import '../../services/vendor_order_service.dart';
import '../../services/api_service.dart';
import '../../widgets/custom_button.dart';

class VendorDashboardScreen extends StatefulWidget {
  const VendorDashboardScreen({super.key});

  @override
  State<VendorDashboardScreen> createState() => _VendorDashboardScreenState();
}

class _VendorDashboardScreenState extends State<VendorDashboardScreen> {
  bool _isLoading = true;
  Map<String, dynamic>? _orderData;
  String? _errorMessage;
  DateTime _selectedDate = DateTime.now();
  String? _vendorName;

  @override
  void initState() {
    super.initState();
    _loadVendorName();
    _fetchOrdersForDate(_selectedDate);
  }

  Future<void> _loadVendorName() async {
    final userData = await ApiService.getUserData();
    if (mounted && userData != null) {
      setState(() {
        _vendorName = userData['name']?.toString() ?? 'Vendor';
      });
    }
  }

  Future<void> _fetchOrdersForDate(DateTime date) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final dateString = DateFormat('yyyy-MM-dd').format(date);
    print('📅 Fetching orders for date: $dateString');
    
    // Try multiple approaches to get orders
    Map<String, dynamic>? response;
    
    // Approach 1: Try order history with date range (same day)
    try {
      response = await VendorOrderService.getOrderHistory(
        startDate: dateString,
        endDate: dateString,
        limit: 1000, // Get all orders for the day
      );
      print('📡 Order history response: success=${response['success']}, orders=${(response['data']?['orders'] as List?)?.length ?? 0}');
    } catch (e) {
      print('❌ Error with order history: $e');
    }
    
    // Approach 2: If history doesn't work, try today's orders and filter
    if (response == null || 
        response['success'] != true || 
        (response['data']?['orders'] as List?)?.isEmpty == true) {
      print('⚠️ Order history returned no data, trying getTodayOrders...');
      response = await VendorOrderService.getTodayOrders();
      
      if (response['success'] == true && response['data'] != null) {
        final allOrders = response['data']['orders'] as List<dynamic>? ?? [];
        print('📦 Total orders from getTodayOrders: ${allOrders.length}');
        
        // Filter orders by delivery_date
        final filteredOrders = allOrders.where((order) {
          return _isOrderForSelectedDate(order);
        }).toList();
        
        print('✅ Filtered orders for $dateString: ${filteredOrders.length}');
        
        // Update response with filtered data
        final originalData = response['data'] as Map? ?? {};
        response = {
          'success': true,
          'data': {
            ...Map<String, dynamic>.from(originalData),
            'orders': filteredOrders,
          }
        };
      }
    }
    
    // Approach 3: Try date-specific endpoint
    if (response == null || 
        response['success'] != true || 
        (response['data']?['orders'] as List?)?.isEmpty == true) {
      print('⚠️ Trying date-specific endpoint...');
      response = await VendorOrderService.getOrdersByDate(date: dateString);
      print('📡 Date-specific response: success=${response['success']}, orders=${(response['data']?['orders'] as List?)?.length ?? 0}');
    }
    
    // If still no data, create empty response
    if (response == null || response['success'] != true) {
      response = {
        'success': true,
        'data': {'orders': []}
      };
    }

    if (mounted) {
      if (response != null && response['success'] == true) {
        final data = response['data'];
        final orders = (data?['orders'] as List<dynamic>?) ?? [];
        print('✅ Final orders count: ${orders.length}');
        if (orders.isNotEmpty) {
          print('📝 Sample order: ${orders[0]}');
        }
        
        setState(() {
          _orderData = data != null 
              ? Map<String, dynamic>.from(data as Map)
              : {'orders': []};
          _isLoading = false;
        });
      } else {
        print('❌ API Error: ${response?['error']}');
        setState(() {
          _errorMessage = response?['error']?['message'] ?? 'Failed to load orders';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _selectDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
      _fetchOrdersForDate(picked);
    }
  }

  Future<void> _updateOrderStatus(int orderId, String status) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    final response = await VendorOrderService.updateOrderStatus(
      orderId: orderId,
      status: status,
    );

    if (mounted) Navigator.pop(context);

    if (response['success'] == true) {
      _fetchOrdersForDate(_selectedDate);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order marked as $status'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(response['error']?['message'] ?? 'Failed to update order'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  // Check if order's delivery date matches selected date
  bool _isOrderForSelectedDate(Map<String, dynamic> order) {
    try {
      final deliveryDateStr = order['delivery_date']?.toString() ?? 
                              order['deliveryDate']?.toString();
      
      if (deliveryDateStr == null || deliveryDateStr.isEmpty) {
        print('⚠️ Order ${order['id']} has no delivery_date');
        return false;
      }

      print('🔍 Checking order ${order['id']}: delivery_date = $deliveryDateStr');

      // Parse the delivery date
      DateTime deliveryDate;
      if (deliveryDateStr.contains('T')) {
        deliveryDate = DateTime.parse(deliveryDateStr);
      } else {
        deliveryDate = DateFormat('yyyy-MM-dd').parse(deliveryDateStr);
      }

      // Compare only the date part (ignore time)
      final selectedDateOnly = DateTime(
        _selectedDate.year,
        _selectedDate.month,
        _selectedDate.day,
      );
      final deliveryDateOnly = DateTime(
        deliveryDate.year,
        deliveryDate.month,
        deliveryDate.day,
      );

      final matches = selectedDateOnly.isAtSameMomentAs(deliveryDateOnly);
      print('📅 Date comparison: $deliveryDateOnly vs $selectedDateOnly = $matches');
      
      return matches;
    } catch (e) {
      print('❌ Error parsing delivery date for order ${order['id']}: $e');
      print('   Order data: $order');
      return false;
    }
  }

  // Check if item is available on selected day
  bool _isItemAvailableOnDay(Map<String, dynamic> menuItem, DateTime date) {
    final isEveryday = (menuItem['isEveryday'] == true) || (menuItem['is_everyday'] == true);
    if (isEveryday) return true;

    final weekday = date.weekday; // 1=Monday, 7=Sunday
    final availableDays = menuItem['availableDays'] ?? menuItem['available_days'];
    
    if (availableDays is List) {
      return availableDays.contains(weekday);
    }
    return false;
  }

  // Get item counts grouped by meal type and filtered by date
  Map<String, Map<String, dynamic>> _getItemCountsByMealType() {
    final orders = _orderData?['orders'] as List<dynamic>? ?? [];
    final itemCounts = <String, Map<String, dynamic>>{};

    for (var order in orders) {
      // First check if order's delivery date matches selected date
      if (!_isOrderForSelectedDate(order)) {
        print('⚠️ Order ${order['id']} delivery date does not match selected date');
        continue;
      }

      // Try to get menu item - check both menu_item and menu_item_snapshot
      Map<String, dynamic>? menuItem = order['menu_item'] as Map<String, dynamic>?;
      if (menuItem == null) {
        menuItem = order['menu_item_snapshot'] as Map<String, dynamic>?;
      }
      
      if (menuItem == null) {
        print('⚠️ Order ${order['id']} has no menu_item or menu_item_snapshot');
        continue;
      }

      // If we have a snapshot without mealType, try to get it from time_slot
      String mealType = (menuItem['mealType'] ?? menuItem['meal_type'] ?? '').toString().toLowerCase();
      
      // If mealType is not in snapshot, infer from time_slot
      if (mealType.isEmpty) {
        final timeSlot = order['time_slot']?.toString() ?? '';
        if (timeSlot.contains('08:00') || timeSlot.contains('09:00')) {
          mealType = 'breakfast';
        } else if (timeSlot.contains('12:00') || timeSlot.contains('13:00')) {
          mealType = 'lunch';
        }
      }
      
      if (mealType != 'breakfast' && mealType != 'lunch') {
        print('⚠️ Order ${order['id']} has unknown mealType: $mealType, time_slot: ${order['time_slot']}');
        continue;
      }

      // Check if item is available on selected day (only if we have full menu item data)
      // If we only have snapshot, skip this check since snapshot doesn't have availableDays
      final hasFullMenuItem = order['menu_item'] != null;
      if (hasFullMenuItem && !_isItemAvailableOnDay(menuItem, _selectedDate)) {
        print('⚠️ Order ${order['id']} menu item not available on selected day');
        continue;
      }

      final itemName = menuItem['name'] ?? 'Unknown Item';
      final key = '$mealType|$itemName';
      final quantity = order['quantity'] as int? ?? 1;

      print('✅ Adding order ${order['id']}: $itemName ($mealType) x$quantity');

      if (itemCounts.containsKey(key)) {
        itemCounts[key]!['count'] += quantity;
        itemCounts[key]!['orders']++;
      } else {
        itemCounts[key] = {
          'count': quantity,
          'orders': 1,
          'emoji': menuItem['emoji'] ?? '🍽️',
          'name': itemName,
          'mealType': mealType,
        };
      }
    }

    print('📊 Final item counts: ${itemCounts.length} items');
    return itemCounts;
  }

  // Get total counts for breakfast and lunch
  Map<String, int> _getTotalCounts() {
    final itemCounts = _getItemCountsByMealType();
    int breakfastTotal = 0;
    int lunchTotal = 0;

    itemCounts.forEach((key, value) {
      if (value['mealType'] == 'breakfast') {
        breakfastTotal += value['count'] as int;
      } else if (value['mealType'] == 'lunch') {
        lunchTotal += value['count'] as int;
      }
    });

    return {
      'breakfast': breakfastTotal,
      'lunch': lunchTotal,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _fetchOrdersForDate(_selectedDate),
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: AppTheme.bodyLarge.copyWith(
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => _fetchOrdersForDate(_selectedDate),
              child: const Text('Retry'),
            ),
          ],
        ),
      )
          : _buildOrdersContent(),
    );
  }

  Widget _buildOrdersContent() {
    final orders = _orderData?['orders'] as List<dynamic>? ?? [];
    print('📊 Building content with ${orders.length} orders');
    
    // Debug: Print all order delivery dates
    for (var order in orders) {
      final deliveryDate = order['delivery_date']?.toString() ?? 
                          order['deliveryDate']?.toString() ?? 'N/A';
      print('   Order ${order['id']}: delivery_date = $deliveryDate');
    }
    
    final itemCounts = _getItemCountsByMealType();
    final totalCounts = _getTotalCounts();

    // Separate items by meal type
    final breakfastItems = itemCounts.entries
        .where((e) => e.value['mealType'] == 'breakfast' && e.value['count'] > 0)
        .map((e) => e.value)
        .toList();
    
    final lunchItems = itemCounts.entries
        .where((e) => e.value['mealType'] == 'lunch' && e.value['count'] > 0)
        .map((e) => e.value)
        .toList();

    return RefreshIndicator(
      onRefresh: () => _fetchOrdersForDate(_selectedDate),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppTheme.paddingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Message
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(AppTheme.paddingMedium),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
              ),
              child: Text(
                'Welcome, ${_vendorName ?? 'Vendor'}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Date Picker
            InkWell(
              onTap: _selectDate,
              child: Container(
                padding: const EdgeInsets.all(AppTheme.paddingMedium),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  boxShadow: AppTheme.cardShadow,
                  border: Border.all(
                    color: AppTheme.primaryColor.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          color: AppTheme.primaryColor,
                        ),
                        const SizedBox(width: 12),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Selected Date',
                              style: AppTheme.bodySmall.copyWith(
                                color: AppTheme.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              DateFormat('EEEE, dd MMM yyyy').format(_selectedDate),
                              style: AppTheme.bodyLarge.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: AppTheme.textSecondary,
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Metrics Cards
            Row(
              children: [
                Expanded(
                  child: _buildMetricCard(
                    'Breakfast',
                    '${totalCounts['breakfast'] ?? 0}',
                    Icons.breakfast_dining,
                    Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildMetricCard(
                    'Lunch',
                    '${totalCounts['lunch'] ?? 0}',
                    Icons.lunch_dining,
                    AppTheme.primaryColor,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Breakfast Section
            if (breakfastItems.isNotEmpty) ...[
              Text(
                'Breakfast Items',
                style: AppTheme.heading3.copyWith(
                  color: Colors.orange,
                ),
              ),
              const SizedBox(height: 12),
              ...breakfastItems.map((item) => _buildMenuItemCard(item)),
              const SizedBox(height: 24),
            ],

            // Lunch Section
            if (lunchItems.isNotEmpty) ...[
              Text(
                'Lunch Items',
                style: AppTheme.heading3.copyWith(
                  color: AppTheme.primaryColor,
                ),
              ),
              const SizedBox(height: 12),
              ...lunchItems.map((item) => _buildMenuItemCard(item)),
            ],

            // Empty State
            if (breakfastItems.isEmpty && lunchItems.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      Icon(
                        Icons.receipt_long_outlined,
                        size: 80,
                        color: Colors.grey[400],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'No orders for selected date',
                        style: AppTheme.bodyLarge.copyWith(
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String label, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 32),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItemCard(Map<String, dynamic> item) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              item['emoji'] ?? '🍽️',
              style: const TextStyle(fontSize: 32),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name'] ?? 'Unknown Item',
                  style: AppTheme.bodyLarge.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${item['orders']} order${item['orders'] > 1 ? 's' : ''}',
                  style: AppTheme.bodySmall.copyWith(
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              'Qty: ${item['count']}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

