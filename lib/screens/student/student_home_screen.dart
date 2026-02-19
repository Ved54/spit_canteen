import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../utils/app_theme.dart';
import '../../services/student_order_service.dart';
import '../../services/api_service.dart';
import 'student_order_screen.dart';
import 'student_profile_screen.dart';
import 'student_menu_view_screen.dart';
import '../login_screen.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  int _selectedIndex = 0;

  final List<Widget> _screens = [
    const StudentHomePage(),
    const StudentOrderScreen(),
    const StudentProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppTheme.primaryColor,
        unselectedItemColor: AppTheme.textSecondary,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.restaurant_menu_outlined),
            activeIcon: Icon(Icons.restaurant_menu),
            label: 'Order',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class StudentHomePage extends StatefulWidget {
  const StudentHomePage({super.key});

  @override
  State<StudentHomePage> createState() => _StudentHomePageState();
}

class _StudentHomePageState extends State<StudentHomePage> {
  bool _isLoading = true;
  int _totalOrdersCount = 0;
  List<Map<String, dynamic>> _upcomingOrders = [];
  String _userName = 'Student';

  // Helper for responsive padding
  double _getResponsivePadding(BuildContext context, double basePadding) {
    final width = MediaQuery.of(context).size.width;
    final scale = width / 360; // Base width for small phones
    final responsivePadding = basePadding * scale;
    // Clamp between min and max
    return responsivePadding.clamp(basePadding * 0.8, basePadding * 1.2);
  }

  // Helper for responsive font size
  double _getResponsiveFontSize(BuildContext context, double baseSize) {
    return AppTheme.fontSize(context, baseSize);
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Load user name
      final name = await ApiService.getUserName();
      if (name != null) {
        _userName = name;
      }

      // Load orders data
      final upcomingOrders = await StudentOrderService.getUpcomingOrders();

      // Sort orders by delivery_date in ascending order (earliest first)
      upcomingOrders.sort((a, b) {
        try {
          String dateStrA = a['delivery_date']?.toString() ?? 
                            a['deliveryDate']?.toString() ?? '';
          String dateStrB = b['delivery_date']?.toString() ?? 
                            b['deliveryDate']?.toString() ?? '';
          
          if (dateStrA.isEmpty || dateStrB.isEmpty) {
            return 0; // Keep original order if date is missing
          }

          DateTime dateA;
          DateTime dateB;
          
          if (dateStrA.contains('T')) {
            dateA = DateTime.parse(dateStrA);
          } else {
            dateA = DateFormat('yyyy-MM-dd').parse(dateStrA);
          }
          
          if (dateStrB.contains('T')) {
            dateB = DateTime.parse(dateStrB);
          } else {
            dateB = DateFormat('yyyy-MM-dd').parse(dateStrB);
          }

          // Compare dates (ascending: earlier dates first)
          return dateA.compareTo(dateB);
        } catch (e) {
          print('Error sorting orders: $e');
          return 0; // Keep original order on error
        }
      });

      setState(() {
        _upcomingOrders = upcomingOrders;
        _isLoading = false;
      });
    } catch (e) {
      print('Error loading data: $e');
      setState(() {
        _isLoading = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading data: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Future<void> _handleLogout() async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.errorColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Logout'),
          ),
        ],
      ),
    );

    if (shouldLogout == true) {
      try {
        await ApiService.clearAuthData();
        final prefs = await SharedPreferences.getInstance();
        await prefs.clear();

        if (mounted) {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (context) => const LoginScreen()),
                (route) => false,
          );
        }
      } catch (e) {
        print('Error during logout: $e');
      }
    }
  }

  void _navigateToAllOrders() {
    // Navigate to profile screen which shows all orders
    if (mounted) {
      // Change bottom nav to profile tab
      final homeScreen = context.findAncestorStateOfType<_StudentHomeScreenState>();
      homeScreen?.setState(() {
        homeScreen._selectedIndex = 2; // Profile tab index
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('College Canteen'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.all(
            _getResponsivePadding(context, AppTheme.paddingLarge),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Welcome Card
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: _getResponsivePadding(context, AppTheme.paddingLarge),
                  vertical: _getResponsivePadding(context, AppTheme.paddingMedium),
                ),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        'Welcome, ',
                        style: TextStyle(
                          fontSize: _getResponsiveFontSize(context, 16),
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    ),
                    Flexible(
                      child: Text(
                        _userName,
                        style: TextStyle(
                          fontSize: _getResponsiveFontSize(context, 16),
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: _getResponsivePadding(context, 24)),

              // Upcoming Orders Section
              if (!_isLoading) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Upcoming Orders',
                      style: AppTheme.heading3.copyWith(
                        fontSize: _getResponsiveFontSize(context, 18),
                      ),
                    ),
                    if (_upcomingOrders.length > 3)
                      TextButton(
                        onPressed: _navigateToAllOrders,
                        child: const Text('View All'),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                if (_upcomingOrders.isEmpty)
                  _buildEmptyState()
                else
                  ..._upcomingOrders.take(3).map((order) => _buildOrderCard(order)),
              ],

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary,
            ),
          ),
          Text(
            title,
            style: AppTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildActionCard(
      BuildContext context,
      String title,
      IconData icon,
      Color color,
      VoidCallback onTap,
      ) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTheme.paddingMedium),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color, size: 28),
            ),
            const SizedBox(height: 8),
            Text(
              title,
              style: AppTheme.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> order) {
    // Extract order details with null safety
    String itemName = 'Unknown Item';
    String emoji = '🍽️';
    String tokenNumber = 'N/A';
    String status = 'pending';
    String deliveryDate = '';
    String timeSlot = '';
    int quantity = 1;

    // Get screen dimensions for responsive sizing
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;

    try {
      // Get menu item details - check multiple possible field names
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
      }

      // Try alternate field names for item details if menuItem is null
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
      timeSlot = order['time_slot']?.toString() ??
          order['timeSlot']?.toString() ??
          '';

      String dateStr = order['delivery_date']?.toString() ??
          order['deliveryDate']?.toString() ?? '';
      if (dateStr.isNotEmpty) {
        DateTime date = DateTime.parse(dateStr);
        deliveryDate = DateFormat('dd MMM yyyy').format(date);
      }
    } catch (e) {
      print('Error parsing order: $e');
      print('Order data: $order');
    }

    return InkWell(
      onTap: () => _showOrderDetailsPopup(order),
      borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      child: Container(
        margin: EdgeInsets.only(bottom: _getResponsivePadding(context, 12)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
          boxShadow: AppTheme.cardShadow,
          border: Border.all(
            color: AppTheme.dividerColor.withValues(alpha: 0.5),
            width: 1,
          ),
        ),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(_getResponsivePadding(context, AppTheme.paddingMedium)),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Emoji
                Container(
                  width: screenWidth * 0.15,
                  height: screenWidth * 0.15,
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    maxWidth: 64,
                    minHeight: 48,
                    maxHeight: 64,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: Center(
                    child: Text(
                      emoji,
                      style: TextStyle(fontSize: screenWidth * 0.075),
                    ),
                  ),
                ),
                SizedBox(width: _getResponsivePadding(context, 12)),

                // Order Details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        itemName,
                        style: AppTheme.bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                          fontSize: _getResponsiveFontSize(context, 16),
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: _getResponsivePadding(context, 8)),
                      Wrap(
                        spacing: _getResponsivePadding(context, 12),
                        runSpacing: _getResponsivePadding(context, 6),
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.confirmation_number,
                                size: _getResponsiveFontSize(context, 14),
                                color: AppTheme.textSecondary,
                              ),
                              SizedBox(width: _getResponsivePadding(context, 4)),
                              Flexible(
                                child: Text(
                                  'Token: $tokenNumber',
                                  style: AppTheme.bodySmall.copyWith(
                                    fontWeight: FontWeight.w500,
                                    fontSize: _getResponsiveFontSize(context, 12),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.shopping_bag,
                                size: _getResponsiveFontSize(context, 14),
                                color: AppTheme.textSecondary,
                              ),
                              SizedBox(width: _getResponsivePadding(context, 4)),
                              Text(
                                'Qty: $quantity',
                                style: AppTheme.bodySmall.copyWith(
                                  fontSize: _getResponsiveFontSize(context, 12),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      if (deliveryDate.isNotEmpty) ...[
                        SizedBox(height: _getResponsivePadding(context, 6)),
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              size: _getResponsiveFontSize(context, 14),
                              color: AppTheme.primaryColor,
                            ),
                            SizedBox(width: _getResponsivePadding(context, 4)),
                            Flexible(
                              child: Text(
                                deliveryDate,
                                style: AppTheme.bodySmall.copyWith(
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: _getResponsiveFontSize(context, 12),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),

                // Status Chip
                _buildStatusChip(status),
              ],
            ),
          ),
        ],
      ),),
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
      padding: EdgeInsets.symmetric(
        horizontal: _getResponsivePadding(context, 12),
        vertical: _getResponsivePadding(context, 6),
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: _getResponsiveFontSize(context, 12),
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }

  void _showOrderDetailsPopup(Map<String, dynamic> order) {
    // Extract order details
    String itemName = 'Unknown Item';
    String emoji = '🍽️';
    String tokenNumber = 'N/A';
    String status = 'pending';
    String deliveryDate = '';
    int quantity = 1;
    double price = 0.0;

    try {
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

      // Try to get price from order directly if not found in menuItem
      if (price == 0.0) {
        // Check total_amount and divide by quantity
        if (order['total_amount'] != null) {
          double totalAmount = 0.0;
          if (order['total_amount'] is String) {
            totalAmount = double.tryParse(order['total_amount']) ?? 0.0;
          } else if (order['total_amount'] is int) {
            totalAmount = (order['total_amount'] as int).toDouble();
          } else if (order['total_amount'] is double) {
            totalAmount = order['total_amount'];
          }
          if (totalAmount > 0 && quantity > 0) {
            price = totalAmount / quantity;
          }
        }
        // Or check price field directly
        else if (order['price'] != null) {
          if (order['price'] is String) {
            price = double.tryParse(order['price']) ?? 0.0;
          } else if (order['price'] is int) {
            price = (order['price'] as int).toDouble();
          } else if (order['price'] is double) {
            price = order['price'];
          }
        }
      }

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

    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenWidth < 360;
    final isLargeScreen = screenWidth > 600;

    showDialog(
      context: context,
      builder: (context) => Dialog(
        insetPadding: EdgeInsets.symmetric(
          horizontal: screenWidth * 0.05,
          vertical: screenHeight * 0.05,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
        ),
        child: Container(
          constraints: BoxConstraints(
            maxWidth: isLargeScreen ? 500 : screenWidth * 0.9,
            maxHeight: screenHeight * 0.85,
          ),
          padding: EdgeInsets.all(_getResponsivePadding(context, AppTheme.paddingLarge)),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusLarge),
            gradient: const LinearGradient(
              colors: [AppTheme.primaryColor, AppTheme.secondaryColor],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Emoji
                Container(
                  width: screenWidth * 0.22,
                  height: screenWidth * 0.22,
                  constraints: const BoxConstraints(
                    minWidth: 60,
                    maxWidth: 100,
                    minHeight: 60,
                    maxHeight: 100,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      emoji,
                      style: TextStyle(
                        fontSize: screenWidth * 0.13,
                      ),
                    ),
                  ),
                ),
                SizedBox(height: screenHeight * 0.025),
                // Token Number - Most Important
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.symmetric(
                    horizontal: screenWidth * 0.05,
                    vertical: screenHeight * 0.015,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'Token Number',
                        style: TextStyle(
                          fontSize: AppTheme.fontSize(context, 12),
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      SizedBox(height: screenHeight * 0.005),
                      Text(
                        tokenNumber,
                        style: TextStyle(
                          fontSize: AppTheme.fontSize(context, 28),
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                          letterSpacing: 2,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: screenHeight * 0.025),
                // Order Details Card
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.all(_getResponsivePadding(context, AppTheme.paddingMedium)),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        itemName,
                        style: TextStyle(
                          fontSize: AppTheme.fontSize(context, 20),
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      SizedBox(height: screenHeight * 0.02),
                      _buildDetailRow(context, 'Quantity', quantity.toString()),
                      _buildDetailRow(context, 'Price', '₹${price.toStringAsFixed(2)}'),
                      _buildDetailRow(context, 'Total', '₹${(price * quantity).toStringAsFixed(2)}'),
                      _buildDetailRow(context, 'Delivery Date', deliveryDate.isNotEmpty ? deliveryDate : 'N/A'),
                      SizedBox(height: screenHeight * 0.015),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Status:',
                            style: TextStyle(
                              fontSize: AppTheme.fontSize(context, 14),
                              fontWeight: FontWeight.w600,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          _buildStatusChip(status),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: screenHeight * 0.025),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppTheme.primaryColor,
                      padding: EdgeInsets.symmetric(
                        horizontal: screenWidth * 0.08,
                        vertical: screenHeight * 0.015,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      'Close',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: AppTheme.fontSize(context, 16),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).size.height * 0.015),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: AppTheme.fontSize(context, 14),
                color: AppTheme.textSecondary,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: TextStyle(
                fontSize: AppTheme.fontSize(context, 14),
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Column(
        children: [
          Icon(
            Icons.inbox_outlined,
            size: 60,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Upcoming Orders',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'You don\'t have any orders scheduled.\nPlace an order to get started!',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }
}