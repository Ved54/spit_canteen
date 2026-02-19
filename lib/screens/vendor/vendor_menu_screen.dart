import 'package:flutter/material.dart';
import '../../utils/app_theme.dart';
import '../../services/vendor_menu_service.dart';

class VendorMenuScreen extends StatefulWidget {
  const VendorMenuScreen({super.key});

  @override
  State<VendorMenuScreen> createState() => _VendorMenuScreenState();
}

class _VendorMenuScreenState extends State<VendorMenuScreen>
    with SingleTickerProviderStateMixin {
  bool _isLoading = true;
  List<dynamic> _menuItems = [];
  String? _errorMessage;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchMenuItems();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  // Helper method to format price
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

  Future<void> _fetchMenuItems() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await VendorMenuService.getMenuItems();

    if (mounted) {
      if (response['success'] == true) {
        final data = response['data'];
        setState(() {
          _menuItems = data['menuItems'] ?? [];
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = response['error']?['message'] ?? 'Failed to load menu items';
          _isLoading = false;
        });
      }
    }
  }

  // Get day name from weekday number (1=Monday, 7=Sunday)
  String _getDayName(int weekday) {
    const days = ['', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return days[weekday] ?? 'Unknown';
  }

  // Filter and sort items by meal type and days
  List<dynamic> _getFilteredItems(String mealType) {
    final filtered = _menuItems.where((item) {
      final itemMealType = (item['mealType'] ?? item['meal_type'] ?? '').toString().toLowerCase();
      return itemMealType == mealType.toLowerCase();
    }).toList();

    // Sort by available days (Monday-Friday priority)
    filtered.sort((a, b) {
      final aDays = _getAvailableDays(a);
      final bDays = _getAvailableDays(b);
      
      // Get first available day (Monday=1, Tuesday=2, etc.)
      final aFirstDay = aDays.isNotEmpty ? aDays.first : 99;
      final bFirstDay = bDays.isNotEmpty ? bDays.first : 99;
      
      return aFirstDay.compareTo(bFirstDay);
    });

    return filtered;
  }

  // Get available days for an item
  List<int> _getAvailableDays(Map<String, dynamic> item) {
    final isEveryday = (item['isEveryday'] == true) || (item['is_everyday'] == true);
    if (isEveryday) {
      return [1, 2, 3, 4, 5]; // Monday-Friday
    }
    
    final days = item['availableDays'] ?? item['available_days'];
    if (days is List) {
      return days.where((d) => d is int && d >= 1 && d <= 5).cast<int>().toList();
    }
    return [];
  }

  // Group items by day
  Map<int, List<dynamic>> _groupItemsByDay(List<dynamic> items) {
    final grouped = <int, List<dynamic>>{};
    
    for (var item in items) {
      final days = _getAvailableDays(item);
      for (var day in days) {
        if (day >= 1 && day <= 5) { // Monday-Friday only
          if (!grouped.containsKey(day)) {
            grouped[day] = [];
          }
          grouped[day]!.add(item);
        }
      }
    }
    
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Menu'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _fetchMenuItems,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Breakfast'),
            Tab(text: 'Lunch'),
          ],
        ),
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
              onPressed: _fetchMenuItems,
              child: const Text('Retry'),
            ),
          ],
        ),
      )
          : _menuItems.isEmpty
          ? _buildEmptyState()
          : TabBarView(
        controller: _tabController,
        children: [
          _buildMealTypeView('breakfast'),
          _buildMealTypeView('lunch'),
        ],
      ),
    );
  }

  Widget _buildMealTypeView(String mealType) {
    final filteredItems = _getFilteredItems(mealType);
    final groupedItems = _groupItemsByDay(filteredItems);

    if (filteredItems.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.restaurant_menu_outlined,
              size: 80,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'No $mealType items',
              style: AppTheme.bodyLarge.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchMenuItems,
      child: ListView.builder(
        padding: const EdgeInsets.all(AppTheme.paddingLarge),
        itemCount: groupedItems.length,
        itemBuilder: (context, index) {
          final day = groupedItems.keys.toList()..sort();
          final currentDay = day[index];
          final items = groupedItems[currentDay]!;
          
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: EdgeInsets.only(bottom: 12, top: index > 0 ? 24 : 0),
                child: Text(
                  _getDayName(currentDay),
                  style: AppTheme.heading3.copyWith(
                    color: AppTheme.primaryColor,
                  ),
                ),
              ),
              ...items.map((item) => _buildMenuItem(item)),
            ],
          );
        },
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
              Icons.restaurant_menu_outlined,
              size: 100,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 24),
            Text(
              'No Menu Items Yet',
              style: AppTheme.heading2.copyWith(
                color: AppTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Menu items will appear here once they are added.',
              style: AppTheme.bodyMedium.copyWith(
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(Map<String, dynamic> item) {
    final category = item['category'] ?? 'veg';
    final isVeg = category == 'veg';
    final availableDays = _getAvailableDays(item);
    final isEveryday = (item['isEveryday'] == true) || (item['is_everyday'] == true);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(AppTheme.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              item['emoji'] ?? '🍽️',
              style: const TextStyle(fontSize: 36),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item['name'] ?? 'Unnamed Item',
                        style: AppTheme.bodyLarge.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: isVeg ? Colors.green : Colors.red,
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        isVeg ? 'VEG' : 'NON-VEG',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  item['description'] ?? '',
                  style: AppTheme.bodySmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Text(
                  '₹${_formatPrice(item['price'])}',
                  style: const TextStyle(
                    fontSize: 18,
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
}
