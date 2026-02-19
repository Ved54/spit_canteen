import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import '../../utils/app_theme.dart';
import '../../widgets/custom_button.dart';
import '../../services/student_menu_service.dart';
import '../../services/student_order_service.dart';

class StudentOrderScreen extends StatefulWidget {
  const StudentOrderScreen({super.key});

  @override
  State<StudentOrderScreen> createState() => _StudentOrderScreenState();
}

class _StudentOrderScreenState extends State<StudentOrderScreen> {
  DateTime? _selectedDate;
  List<Map<String, dynamic>> _menuItems = [];
  List<Map<String, dynamic>> _cart = []; // Cart items with menuItemId and quantity
  bool _isLoading = true;
  bool _isPlacingOrder = false;
  String _selectedMealType = 'lunch'; // 'breakfast' | 'lunch'

  @override
  void initState() {
    super.initState();
    // Require user to pick a date and meal before loading items
    setState(() {
      _isLoading = false;
    });
    _loadCartState();
  }

  Future<void> _loadCartState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartJson = prefs.getString('cart_state');
      if (cartJson != null) {
        final cartData = jsonDecode(cartJson) as Map<String, dynamic>;
        if (mounted) {
          setState(() {
            _cart = List<Map<String, dynamic>>.from(cartData['cart'] ?? []);
            _selectedDate = cartData['selectedDate'] != null
                ? DateTime.parse(cartData['selectedDate'])
                : null;
            _selectedMealType = cartData['selectedMealType'] ?? 'lunch';
          });
          // Load menu items if date is selected
          if (_selectedDate != null) {
            _loadMenuItems();
          }
        }
      }
    } catch (e) {
      print('Error loading cart state: $e');
    }
  }

  Future<void> _saveCartState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final cartData = {
        'cart': _cart,
        'selectedDate': _selectedDate?.toIso8601String(),
        'selectedMealType': _selectedMealType,
      };
      await prefs.setString('cart_state', jsonEncode(cartData));
    } catch (e) {
      print('Error saving cart state: $e');
    }
  }

  Future<void> _loadMenuItems() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
    });

    try {
      if (_selectedDate == null) {
        setState(() {
          _menuItems = [];
          _isLoading = false;
        });
        return;
      }
      final items = await StudentMenuService.getMenuForDateAndMeal(
        date: _selectedDate!,
        mealType: _selectedMealType,
      );
      if (!mounted) return;

      setState(() {
        _menuItems = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading menu: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  bool _canOrderForToday() {
    final now = DateTime.now();
    if (_selectedMealType == 'breakfast') {
      // Breakfast cannot be ordered for the same day
      return false;
    }
    // Lunch same-day ordering allowed only before 9 AM
    return now.hour < 9;
  }

  void _selectDate() async {
    final now = DateTime.now();
    // Breakfast must be next day or later; Lunch follows 9 AM cutoff
    final firstDate = _selectedMealType == 'breakfast'
        ? now.add(const Duration(days: 1))
        : (_canOrderForToday() ? now : now.add(const Duration(days: 1)));

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: firstDate,
      firstDate: firstDate,
      lastDate: now.add(const Duration(days: 30)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.primaryColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
      });
      _saveCartState();
      await _loadMenuItems();
    }
  }

  void _addToCart(Map<String, dynamic> item) {
    setState(() {
      // Check if item already in cart
      int existingIndex = _cart.indexWhere(
            (cartItem) => cartItem['menuItemId'] == item['id'],
      );

      if (existingIndex != -1) {
        // Item exists, increase quantity (max 5)
        if (_cart[existingIndex]['quantity'] < 5) {
          _cart[existingIndex]['quantity']++;
        }
      } else {
        // Add new item to cart
        _cart.add({
          'menuItemId': item['id'],
          'quantity': 1,
          'name': item['name'],
          'emoji': item['emoji'],
          'price': _parsePrice(item['price']),
        });
      }
    });
    _saveCartState();
  }

  void _removeFromCart(int index) {
    setState(() {
      _cart.removeAt(index);
    });
    _saveCartState();
  }

  void _updateQuantity(int index, int change) {
    setState(() {
      int newQuantity = _cart[index]['quantity'] + change;
      if (newQuantity > 0 && newQuantity <= 5) {
        _cart[index]['quantity'] = newQuantity;
      }
    });
    _saveCartState();
  }

  double _parsePrice(dynamic price) {
    try {
      if (price is String) {
        return double.parse(price);
      } else if (price is int) {
        return price.toDouble();
      } else if (price is double) {
        return price;
      }
    } catch (e) {
      print('Error parsing price: $e');
    }
    return 0.0;
  }

  double _calculateTotal() {
    double total = 0.0;
    for (var item in _cart) {
      total += (item['price'] as double) * (item['quantity'] as int);
    }
    return total;
  }

  void _showOrderConfirmation() {
    if (_selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a delivery date')),
      );
      return;
    }

    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add items to cart')),
      );
      return;
    }

    // Show confirmation dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Order'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Order Summary:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 12),

              // Cart items
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ..._cart.map((item) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Text(item['emoji'] ?? '🍽️'),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              '${item['name']} x${item['quantity']}',
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          Text(
                            '₹${((item['price'] as double) * (item['quantity'] as int)).toStringAsFixed(2)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    )),
                    const Divider(),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Total:',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          '₹${_calculateTotal().toStringAsFixed(2)}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                            color: AppTheme.primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Delivery details
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Delivery Date: ${DateFormat('dd MMM yyyy').format(_selectedDate!)}',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Warning message
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: AppTheme.warningColor.withValues(alpha: 0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      color: AppTheme.warningColor,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Once order is placed, you cannot cancel it.',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.warningColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),
              const Text(
                'Please collect your order at the scheduled time and pay at the counter.',
                style: TextStyle(fontSize: 12, color: AppTheme.textSecondary),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _placeOrder();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Confirm Order'),
          ),
        ],
      ),
    );
  }

  Future<void> _placeOrder() async {
    setState(() {
      _isPlacingOrder = true;
    });

    try {
      // Format delivery date
      String deliveryDate = DateFormat('yyyy-MM-dd').format(_selectedDate!);

      // Place all orders
      List<Map<String, dynamic>> cartItems = _cart.map((item) => {
        'menuItemId': item['menuItemId'],
        'quantity': item['quantity'],
      }).toList();

      final results = await StudentOrderService.placeMultipleOrders(
        cartItems: cartItems,
        deliveryDate: deliveryDate,
        timeSlot: _selectedMealType == 'breakfast' ? '08:00-09:00' : '12:00-13:00',
      );

      setState(() {
        _isPlacingOrder = false;
      });

      // Check if all orders were successful
      int successCount = 0;
      int failCount = 0;
      List<String> tokenNumbers = [];

      for (var result in results) {
        if (result['success'] == true) {
          successCount++;
          if (result['data']?['order']?['token_number'] != null) {
            tokenNumbers.add(result['data']['order']['token_number']);
          }
        } else {
          failCount++;
        }
      }

      if (mounted) {
        if (successCount > 0) {
          // Show success dialog
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Order Placed Successfully! 🎉'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('$successCount order(s) placed successfully!'),
                  if (failCount > 0) Text('$failCount order(s) failed.'),
                  const SizedBox(height: 12),
                  if (tokenNumbers.isNotEmpty) ...[
                    const Text(
                      'Your Token Numbers:',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    ...tokenNumbers.map((token) => Text('• $token')),
                  ],
                  const SizedBox(height: 12),
                  const Text(
                    'Please collect your orders at the scheduled time.',
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ),
              actions: [
                ElevatedButton(
                  onPressed: () async {
                    Navigator.pop(context);
                    // Clear cart and date
                    setState(() {
                      _cart.clear();
                      _selectedDate = null;
                    });
                    // Clear saved cart state
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.remove('cart_state');
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('OK'),
                ),
              ],
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Failed to place orders. Please try again.'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    } catch (e) {
      setState(() {
        _isPlacingOrder = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error placing order: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final canOrderToday = _canOrderForToday();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Place Order'),
        actions: [
          if (_cart.isNotEmpty)
            Stack(
              children: [
                IconButton(
                  icon: const Icon(Icons.shopping_cart),
                  onPressed: () {
                    // Scroll to cart section
                  },
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: AppTheme.errorColor,
                      shape: BoxShape.circle,
                    ),
                    constraints: const BoxConstraints(
                      minWidth: 16,
                      minHeight: 16,
                    ),
                    child: Text(
                      _cart.length.toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: const EdgeInsets.all(AppTheme.paddingLarge),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Meal Type selector
            const Text(
              'Select Meal',
              style: AppTheme.heading3,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Breakfast'),
                    selected: _selectedMealType == 'breakfast',
                    onSelected: (v) async {
                      if (!v) return;
                      setState(() {
                        _selectedMealType = 'breakfast';
                        _cart.clear(); // prevent mixing meals in one cart
                      });
                      // Reset date if it was today (breakfast same-day not allowed)
                      if (_selectedDate != null) {
                        final now = DateTime.now();
                        final todayOnly = DateTime(now.year, now.month, now.day);
                        final sel = DateTime(_selectedDate!.year, _selectedDate!.month, _selectedDate!.day);
                        if (sel.isAtSameMomentAs(todayOnly)) {
                          setState(() {
                            _selectedDate = null;
                          });
                        }
                      }
                      _saveCartState();
                      await _loadMenuItems();
                    },
                    selectedColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Lunch'),
                    selected: _selectedMealType == 'lunch',
                    onSelected: (v) async {
                      if (!v) return;
                      setState(() {
                        _selectedMealType = 'lunch';
                        _cart.clear();
                      });
                      _saveCartState();
                      await _loadMenuItems();
                    },
                    selectedColor: AppTheme.primaryColor.withValues(alpha: 0.15),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),
            // Caution Message
            Container(
              padding: const EdgeInsets.all(AppTheme.paddingMedium),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                border: Border.all(
                  color: AppTheme.primaryColor.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppTheme.primaryColor,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'All items in your cart must be from the same meal and date.',
                      style: AppTheme.bodySmall.copyWith(
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Order Timing Notice
            if (_selectedMealType == 'lunch' && !canOrderToday)
              Container(
                padding: const EdgeInsets.all(AppTheme.paddingMedium),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      color: AppTheme.warningColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Today\'s order time has passed (9 AM). You can order for tomorrow onwards.',
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.warningColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            if (_selectedMealType == 'breakfast')
              Container(
                padding: const EdgeInsets.all(AppTheme.paddingMedium),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppTheme.warningColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.breakfast_dining,
                      color: AppTheme.warningColor,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Breakfast for the same day cannot be ordered. Please select tomorrow or later.',
                        style: AppTheme.bodySmall.copyWith(
                          color: AppTheme.warningColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Date Selection
            const Text(
              'Select Delivery Date',
              style: AppTheme.heading3,
            ),
            const SizedBox(height: 12),
            InkWell(
              onTap: _selectDate,
              child: Container(
                padding: const EdgeInsets.all(AppTheme.paddingMedium),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  border: Border.all(color: AppTheme.dividerColor),
                  boxShadow: AppTheme.cardShadow,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.calendar_today, color: AppTheme.primaryColor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _selectedDate != null
                            ? DateFormat('EEEE, dd MMMM yyyy').format(_selectedDate!)
                            : 'Choose a delivery date',
                        style: AppTheme.bodyMedium,
                      ),
                    ),
                    const Icon(Icons.arrow_forward_ios, size: 16),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Menu Items
            const Text(
              'Select Items',
              style: AppTheme.heading3,
            ),
            const SizedBox(height: 12),

            if (_selectedDate == null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
                child: const Text(
                  'Please select a date to view available items for the chosen meal.',
                  style: TextStyle(fontSize: 14),
                ),
              )
            else if (_menuItems.isEmpty)
              _buildEmptyMenu()
            else
              ..._menuItems.map((item) => _buildMenuItem(item)),

            const SizedBox(height: 24),

            // Cart Section
            if (_cart.isNotEmpty) ...[
              const Text(
                'Your Cart',
                style: AppTheme.heading3,
              ),
              const SizedBox(height: 12),
              ..._cart.asMap().entries.map((entry) {
                int index = entry.key;
                Map<String, dynamic> item = entry.value;
                return _buildCartItem(item, index);
              }),

              const SizedBox(height: 16),

              // Total
              Container(
                padding: const EdgeInsets.all(AppTheme.paddingMedium),
                decoration: BoxDecoration(
                  color: AppTheme.primaryColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Total Amount:',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '₹${_calculateTotal().toStringAsFixed(2)}',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryColor,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Place Order Button
              if (_isPlacingOrder)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      SizedBox(width: 12),
                      Text(
                        'Placing Order...',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                )
              else
                CustomButton(
                  text: 'Place Order',
                  onPressed: _showOrderConfirmation,
                  icon: Icons.check_circle,
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(Map<String, dynamic> item) {
    String name = item['name'] ?? 'Unknown Item';
    String emoji = item['emoji'] ?? '🍽️';
    String description = item['description'] ?? '';
    double price = _parsePrice(item['price']);
    String category = (item['category'] ?? 'veg').toString().toLowerCase();

    bool isInCart = _cart.any((cartItem) => cartItem['menuItemId'] == item['id']);
    int cartQuantity = isInCart
        ? _cart.firstWhere((cartItem) => cartItem['menuItemId'] == item['id'])['quantity']
        : 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(
          color: isInCart ? AppTheme.primaryColor : AppTheme.dividerColor,
          width: isInCart ? 2 : 1,
        ),
        boxShadow: isInCart ? AppTheme.cardShadow : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Main content row
          Padding(
            padding: const EdgeInsets.all(AppTheme.paddingMedium),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Emoji icon
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  child: Center(
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 32),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Item details
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Name with category badge
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              name,
                              style: AppTheme.bodyLarge.copyWith(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Category badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: category == 'veg'
                                  ? AppTheme.successColor.withOpacity(0.1)
                                  : AppTheme.errorColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              category == 'veg' ? '🌱' : '🍗',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                        ],
                      ),
                      // Description
                      if (description.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          description,
                          style: AppTheme.bodySmall.copyWith(
                            fontSize: 13,
                            color: AppTheme.textSecondary,
                            height: 1.4,
                          ),
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      const SizedBox(height: 8),
                      // Price
                      Text(
                        '₹${price.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Action bar with button
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.paddingMedium,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: isInCart
                  ? AppTheme.primaryColor.withOpacity(0.05)
                  : Colors.grey[50],
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(AppTheme.radiusMedium),
                bottomRight: Radius.circular(AppTheme.radiusMedium),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Cart quantity indicator
                if (isInCart)
                  Row(
                    children: [
                      Icon(
                        Icons.shopping_cart,
                        size: 16,
                        color: AppTheme.primaryColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '$cartQuantity in cart',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  )
                else
                  const SizedBox.shrink(),
                // Add to cart button
                ElevatedButton.icon(
                  onPressed: () => _addToCart(item),
                  icon: Icon(
                    isInCart ? Icons.add_circle : Icons.add_shopping_cart,
                    size: 18,
                  ),
                  label: Text(isInCart ? 'Add More' : 'Add'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: isInCart
                        ? AppTheme.primaryColor.withOpacity(0.9)
                        : AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    minimumSize: const Size(0, 36),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCartItem(Map<String, dynamic> item, int index) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(AppTheme.paddingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(color: AppTheme.primaryColor),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Text(
            item['emoji'] ?? '🍽️',
            style: const TextStyle(fontSize: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name'] ?? 'Unknown',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '₹${(item['price'] as double).toStringAsFixed(2)} each',
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          // Quantity controls
          Row(
            children: [
              IconButton(
                onPressed: () => _updateQuantity(index, -1),
                icon: const Icon(Icons.remove_circle_outline),
                color: AppTheme.primaryColor,
                iconSize: 28,
              ),
              Text(
                item['quantity'].toString(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              IconButton(
                onPressed: item['quantity'] < 5
                    ? () => _updateQuantity(index, 1)
                    : null,
                icon: const Icon(Icons.add_circle_outline),
                color: AppTheme.primaryColor,
                iconSize: 28,
              ),
            ],
          ),

          // Remove button
          IconButton(
            onPressed: () => _removeFromCart(index),
            icon: const Icon(Icons.delete_outline),
            color: AppTheme.errorColor,
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyMenu() {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
      ),
      child: Column(
        children: [
          Icon(
            Icons.restaurant_menu_outlined,
            size: 60,
            color: Colors.grey[400],
          ),
          const SizedBox(height: 16),
          Text(
            'No Menu Items Available',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Vendors haven\'t uploaded any items yet.',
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