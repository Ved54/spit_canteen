import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../utils/app_theme.dart';
import '../../services/vendor_order_service.dart';
import '../../services/api_service.dart';
import '../../services/api_constants.dart';
import '../../widgets/custom_button.dart';

class VendorOrderListScreen extends StatefulWidget {
  const VendorOrderListScreen({super.key});

  @override
  State<VendorOrderListScreen> createState() => _VendorOrderListScreenState();
}

class _VendorOrderListScreenState extends State<VendorOrderListScreen> {
  bool _isLoading = true;
  List<dynamic> _orders = [];
  List<dynamic> _filteredOrders = [];
  String? _errorMessage;
  final TextEditingController _searchController = TextEditingController();
  Map<int, Map<String, dynamic>> _studentCache = {}; // Cache for student data
  
  // Filters
  DateTime _selectedDate = DateTime.now();
  String? _selectedMealType; // null = all, 'breakfast', 'lunch'
  String? _selectedStatus; // null = all, 'pending', 'prepared', 'delivered'

  @override
  void initState() {
    super.initState();
    _fetchOrdersForDate(_selectedDate);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchOrdersForDate(DateTime date) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final dateString = DateFormat('yyyy-MM-dd').format(date);
    
    // Try order history with date range
    var response = await VendorOrderService.getOrderHistory(
      startDate: dateString,
      endDate: dateString,
      limit: 1000,
    );

    // Fallback to today's orders if history doesn't work
    if (response['success'] != true || 
        (response['data']?['orders'] as List?)?.isEmpty == true) {
      response = await VendorOrderService.getTodayOrders();
      
      // Filter by delivery_date client-side
      if (response['success'] == true && response['data'] != null) {
        final allOrders = response['data']['orders'] as List<dynamic>? ?? [];
        final filteredOrders = allOrders.where((order) {
          return _isOrderForSelectedDate(order);
        }).toList();
        
        response = {
          'success': true,
          'data': {
            ...Map<String, dynamic>.from(response['data'] as Map),
            'orders': filteredOrders,
          }
        };
      }
    }

    if (mounted) {
      if (response['success'] == true) {
        final data = response['data'];
        final orders = (data?['orders'] as List<dynamic>?) ?? [];
        
        // Enrich orders with student data
        await _enrichOrdersWithStudentData(orders);
        
        if (mounted) {
          setState(() {
            _orders = orders;
            _applyFilters();
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage = response['error']?['message'] ?? 'Failed to load orders';
            _isLoading = false;
          });
        }
      }
    }
  }

  Future<void> _enrichOrdersWithStudentData(List<dynamic> orders) async {
    // Collect unique student IDs
    final Set<int> studentIds = {};
    for (var order in orders) {
      final studentId = order['student_id'];
      if (studentId != null && studentId is int) {
        studentIds.add(studentId);
      }
    }

    // Fetch student data for all unique IDs
    for (var studentId in studentIds) {
      if (!_studentCache.containsKey(studentId)) {
        try {
          final response = await ApiService.get(
            ApiConstants.studentDetails(studentId),
            requiresAuth: true,
          );
          
          if (response['success'] == true && response['data'] != null) {
            final data = response['data'];
            // Handle different API response structures
            final studentData = data['student'] ?? 
                              data['studentData'] ?? 
                              (data is Map ? data : null);
            if (studentData != null && studentData is Map) {
              _studentCache[studentId] = Map<String, dynamic>.from(studentData as Map);
            }
          }
        } catch (e) {
          print('Error fetching student $studentId: $e');
        }
      }
    }

    // Attach student data to orders
    for (var order in orders) {
      final studentId = order['student_id'];
      if (studentId != null && _studentCache.containsKey(studentId)) {
        order['student'] = _studentCache[studentId];
      }
    }
  }

  bool _isOrderForSelectedDate(Map<String, dynamic> order) {
    try {
      final deliveryDateStr = order['delivery_date']?.toString() ?? 
                              order['deliveryDate']?.toString() ?? '';
      
      if (deliveryDateStr.isEmpty) return false;

      DateTime deliveryDate;
      if (deliveryDateStr.contains('T')) {
        deliveryDate = DateTime.parse(deliveryDateStr);
      } else {
        deliveryDate = DateFormat('yyyy-MM-dd').parse(deliveryDateStr);
      }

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

      return selectedDateOnly.isAtSameMomentAs(deliveryDateOnly);
    } catch (e) {
      return false;
    }
  }

  void _applyFilters() {
    setState(() {
      _filteredOrders = _orders.where((order) {
        // Search filter
        if (_searchController.text.isNotEmpty) {
          final tokenNumber = order['token_number']?.toString().toLowerCase() ?? '';
          if (!tokenNumber.contains(_searchController.text.toLowerCase())) {
            return false;
          }
        }

        // Status filter
        if (_selectedStatus != null) {
          final orderStatus = (order['status'] ?? 'pending').toString().toLowerCase();
          if (orderStatus != _selectedStatus!.toLowerCase()) {
            return false;
          }
        }

        // Meal type filter
        if (_selectedMealType != null) {
          // Try to get meal type from menu_item or menu_item_snapshot
          Map<String, dynamic>? menuItem = order['menu_item'] as Map<String, dynamic>?;
          if (menuItem == null) {
            menuItem = order['menu_item_snapshot'] as Map<String, dynamic>?;
          }
          
          String mealType = '';
          if (menuItem != null) {
            mealType = (menuItem['mealType'] ?? menuItem['meal_type'] ?? '').toString().toLowerCase();
          }
          
          // If mealType not found, infer from time_slot
          if (mealType.isEmpty) {
            final timeSlot = order['time_slot']?.toString() ?? '';
            if (timeSlot.contains('08:00') || timeSlot.contains('09:00')) {
              mealType = 'breakfast';
            } else if (timeSlot.contains('12:00') || timeSlot.contains('13:00')) {
              mealType = 'lunch';
            }
          }
          
          if (mealType != _selectedMealType!.toLowerCase()) {
            return false;
          }
        }

        return true;
      }).toList();
    });
  }

  void _filterOrdersByToken(String query) {
    _applyFilters();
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
      builder: (context) => const Center(child: CircularProgressIndicator()),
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

  Future<void> _markAllAsPrepared() async {
    // Get all pending orders for the selected date
    final pendingOrders = _filteredOrders.where((order) {
      final status = (order['status'] ?? 'pending').toString().toLowerCase();
      return status == 'pending';
    }).toList();

    if (pendingOrders.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No pending orders to mark as prepared'),
          backgroundColor: AppTheme.warningColor,
        ),
      );
      return;
    }

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Mark All as Prepared'),
        content: Text(
          'Are you sure you want to mark all ${pendingOrders.length} pending order(s) for ${DateFormat('dd MMM yyyy').format(_selectedDate)} as prepared?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Mark All'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    // Update all orders
    int successCount = 0;
    int failCount = 0;

    for (var order in pendingOrders) {
      final response = await VendorOrderService.updateOrderStatus(
        orderId: order['id'],
        status: 'prepared',
      );
      
      if (response['success'] == true) {
        successCount++;
      } else {
        failCount++;
      }
    }

    if (mounted) Navigator.pop(context);

    // Refresh orders
    _fetchOrdersForDate(_selectedDate);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            successCount > 0
                ? '$successCount order(s) marked as prepared${failCount > 0 ? ', $failCount failed' : ''}'
                : 'Failed to update orders',
          ),
          backgroundColor: successCount > 0 ? AppTheme.successColor : AppTheme.errorColor,
        ),
      );
    }
  }

  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.5,
        maxChildSize: 0.9,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(AppTheme.paddingLarge),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: Colors.grey[300],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              // Title
              Text(
                'Filter Orders',
                style: AppTheme.heading2.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              // Meal Type Filter
              Text(
                'Meal Type',
                style: AppTheme.bodyLarge.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFilterChip(
                    label: 'All',
                    isSelected: _selectedMealType == null,
                    onTap: () {
                      setState(() {
                        _selectedMealType = null;
                        _applyFilters();
                      });
                      Navigator.pop(context);
                    },
                  ),
                  _buildFilterChip(
                    label: 'Breakfast',
                    isSelected: _selectedMealType == 'breakfast',
                    onTap: () {
                      setState(() {
                        _selectedMealType = 'breakfast';
                        _applyFilters();
                      });
                      Navigator.pop(context);
                    },
                  ),
                  _buildFilterChip(
                    label: 'Lunch',
                    isSelected: _selectedMealType == 'lunch',
                    onTap: () {
                      setState(() {
                        _selectedMealType = 'lunch';
                        _applyFilters();
                      });
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Status Filter
              Text(
                'Status',
                style: AppTheme.bodyLarge.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _buildFilterChip(
                    label: 'All',
                    isSelected: _selectedStatus == null,
                    onTap: () {
                      setState(() {
                        _selectedStatus = null;
                        _applyFilters();
                      });
                      Navigator.pop(context);
                    },
                  ),
                  _buildFilterChip(
                    label: 'Pending',
                    isSelected: _selectedStatus == 'pending',
                    onTap: () {
                      setState(() {
                        _selectedStatus = 'pending';
                        _applyFilters();
                      });
                      Navigator.pop(context);
                    },
                  ),
                  _buildFilterChip(
                    label: 'Prepared',
                    isSelected: _selectedStatus == 'prepared',
                    onTap: () {
                      setState(() {
                        _selectedStatus = 'prepared';
                        _applyFilters();
                      });
                      Navigator.pop(context);
                    },
                  ),
                  _buildFilterChip(
                    label: 'Delivered',
                    isSelected: _selectedStatus == 'delivered',
                    onTap: () {
                      setState(() {
                        _selectedStatus = 'delivered';
                        _applyFilters();
                      });
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
              const Spacer(),
              // Clear Filters Button
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _selectedMealType = null;
                      _selectedStatus = null;
                      _applyFilters();
                    });
                    Navigator.pop(context);
                  },
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    side: BorderSide(color: AppTheme.primaryColor),
                  ),
                  child: Text(
                    'Clear Filters',
                    style: TextStyle(color: AppTheme.primaryColor),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order List'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => _fetchOrdersForDate(_selectedDate),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showFilterBottomSheet,
        backgroundColor: AppTheme.primaryColor,
        child: const Icon(Icons.filter_list),
      ),
      body: Column(
        children: [
          // Date Picker
          Container(
            padding: const EdgeInsets.all(AppTheme.paddingMedium),
            color: Colors.white,
            child: InkWell(
              onTap: _selectDate,
              child: Container(
                padding: const EdgeInsets.all(AppTheme.paddingMedium),
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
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
          ),

          // Bulk Action Button
          if (_filteredOrders.any((order) => 
              (order['status'] ?? 'pending').toString().toLowerCase() == 'pending'))
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTheme.paddingMedium,
                vertical: AppTheme.paddingSmall,
              ),
              color: Colors.white,
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _markAllAsPrepared,
                  icon: const Icon(Icons.check_circle),
                  label: const Text('Mark All Pending as Prepared'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),

          // Search Bar
          Container(
            padding: const EdgeInsets.all(AppTheme.paddingMedium),
            color: Colors.white,
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by token number...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _filterOrdersByToken('');
                  },
                )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  borderSide: BorderSide(color: AppTheme.dividerColor),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  borderSide: BorderSide(color: AppTheme.dividerColor),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
              onChanged: _filterOrdersByToken,
            ),
          ),

          // Orders List
          Expanded(
            child: _isLoading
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
                : _filteredOrders.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history,
                    size: 80,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _searchController.text.isNotEmpty
                        ? 'No orders found for "${_searchController.text}"'
                        : 'No orders for selected date',
                    style: AppTheme.bodyLarge.copyWith(
                      color: AppTheme.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: () => _fetchOrdersForDate(_selectedDate),
              child: ListView.builder(
                padding: const EdgeInsets.all(AppTheme.paddingLarge),
                itemCount: _filteredOrders.length,
                itemBuilder: (context, index) {
                  final order = _filteredOrders[index];
                  return _buildOrderCard(order);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    // Try multiple ways to get student data
    Map<String, dynamic>? student = order['student'] as Map<String, dynamic>?;
    if (student == null) {
      // Try alternative field names
      student = order['student_data'] as Map<String, dynamic>?;
    }
    if (student == null && order['student_id'] != null) {
      // If only student_id is available, create a minimal student object
      student = {
        'id': order['student_id'],
        'name': null, // Will be handled in display
      };
    }
    
    // Try to get menu item - check both menu_item and menu_item_snapshot
    Map<String, dynamic>? menuItem = order['menu_item'] as Map<String, dynamic>?;
    if (menuItem == null) {
      menuItem = order['menu_item_snapshot'] as Map<String, dynamic>?;
    }
    
    final status = order['status'] ?? 'pending';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(AppTheme.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Student Name and Token Number - Prominent Display
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  menuItem?['emoji'] ?? '🍽️',
                  style: const TextStyle(fontSize: 24),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      student?['name']?.toString() ?? 
                      student?['student_name']?.toString() ??
                      (order['student_id'] != null 
                        ? 'Student #${order['student_id']}' 
                        : 'Unknown Student'),
                      style: AppTheme.bodyLarge.copyWith(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.confirmation_number,
                          size: 16,
                          color: AppTheme.primaryColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          order['token_number'] ?? 'N/A',
                          style: AppTheme.bodyMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _buildStatusChip(status),
            ],
          ),
          const Divider(height: 24),
          // Item Details
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      menuItem?['name'] ?? 'Unknown Item',
                      style: AppTheme.bodyMedium.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.shopping_cart, size: 14, color: AppTheme.textSecondary),
                        const SizedBox(width: 4),
                        Text(
                          'Qty: ${order['quantity'] ?? 1}',
                          style: AppTheme.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '₹${_formatPrice(order['total_amount'])}',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  Text(
                    _formatDate(order['delivery_date']),
                    style: AppTheme.bodySmall,
                  ),
                ],
              ),
            ],
          ),

          // Action Buttons for status change
          if (status == 'pending' || status == 'prepared') ...[
            const SizedBox(height: 16),
            Row(
              children: [
                if (status == 'pending') ...[
                  Expanded(
                    child: CustomButton(
                      text: 'Mark as Prepared',
                      onPressed: () => _updateOrderStatus(order['id'], 'prepared'),
                      backgroundColor: AppTheme.primaryColor,
                      icon: Icons.check_circle,
                    ),
                  ),
                ],
                if (status == 'prepared') ...[
                  Expanded(
                    child: CustomButton(
                      text: 'Mark as Delivered',
                      onPressed: () => _updateOrderStatus(order['id'], 'delivered'),
                      backgroundColor: AppTheme.successColor,
                      icon: Icons.delivery_dining,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatusChip(String status) {
    Color color;
    String text;

    switch (status) {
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
        color: color.withValues(alpha: 0.1),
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

  String _formatPrice(dynamic price) {
    if (price == null) return '0.00';

    if (price is String) {
      final parsedPrice = double.tryParse(price);
      return parsedPrice?.toStringAsFixed(2) ?? '0.00';
    } else if (price is num) {
      return price.toStringAsFixed(2);
    }

    return '0.00';
  }

  String _formatDate(dynamic date) {
    if (date == null) return 'N/A';

    try {
      DateTime dateTime;
      if (date is String) {
        dateTime = DateTime.parse(date);
      } else if (date is DateTime) {
        dateTime = date;
      } else {
        return 'N/A';
      }

      return DateFormat('dd MMM yyyy').format(dateTime);
    } catch (e) {
      return 'N/A';
    }
  }

  Widget _buildFilterChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected 
              ? AppTheme.primaryColor 
              : Colors.grey[100],
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected 
                ? AppTheme.primaryColor 
                : Colors.grey[300]!,
            width: 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected)
              const Icon(
                Icons.check_circle,
                size: 16,
                color: Colors.white,
              ),
            if (isSelected) const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                color: isSelected ? Colors.white : AppTheme.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
