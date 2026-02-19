import 'package:flutter/foundation.dart';
import '../models/models.dart';

class AppProvider with ChangeNotifier {
  // Authentication
  String? _authToken;
  String? _userRole;
  Map<String, dynamic>? _userData;

  String? get authToken => _authToken;
  String? get userRole => _userRole;
  Map<String, dynamic>? get userData => _userData;

  void setAuthToken(String token) {
    _authToken = token;
    notifyListeners();
  }

  void setUserRole(String role) {
    _userRole = role;
    notifyListeners();
  }

  void setUserData(Map<String, dynamic> data) {
    _userData = data;
    notifyListeners();
  }

  void logout() {
    _authToken = null;
    _userRole = null;
    _userData = null;
    notifyListeners();
  }

  // Static Menu Items
  final List<MenuItem> _menuItems = [
    MenuItem(
      id: '1',
      name: 'Simple Thali',
      price: 50.0,
      description: 'Dal, Rice, 2 Roti, Sabzi, Salad',
      emoji: '🍛',
    ),
    MenuItem(
      id: '2',
      name: 'Special Thali',
      price: 70.0,
      description: 'Dal, Rice, 3 Roti, Paneer Sabzi, Salad, Sweet',
      emoji: '🍱',
    ),
    MenuItem(
      id: '3',
      name: 'Deluxe Thali',
      price: 90.0,
      description: 'Dal, Rice, 4 Roti, Special Sabzi, Raita, Sweet, Papad',
      emoji: '🍲',
    ),
    MenuItem(
      id: '4',
      name: 'Premium Thali',
      price: 110.0,
      description: 'Dal, Jeera Rice, 4 Roti, 2 Sabzi, Raita, Sweet, Papad, Pickle',
      emoji: '🍽️',
    ),
  ];

  List<MenuItem> get menuItems => _menuItems;

  void addMenuItem(MenuItem item) {
    _menuItems.add(item);
    notifyListeners();
  }

  void updateMenuItem(String id, MenuItem updatedItem) {
    final index = _menuItems.indexWhere((item) => item.id == id);
    if (index != -1) {
      _menuItems[index] = updatedItem;
      notifyListeners();
    }
  }

  void deleteMenuItem(String id) {
    _menuItems.removeWhere((item) => item.id == id);
    notifyListeners();
  }

  // Static Orders Data
  final List<Order> _orders = [
    Order(
      id: 'ORD001',
      studentName: 'Rahul Sharma',
      studentRollNo: '2021CS001',
      studentEmail: 'rahul@college.edu',
      item: MenuItem(
        id: '2',
        name: 'Special Thali',
        price: 70.0,
        description: 'Dal, Rice, 3 Roti, Paneer Sabzi, Salad, Sweet',
        emoji: '🍱',
      ),
      quantity: 1,
      orderDate: DateTime.now().subtract(const Duration(hours: 2)),
      deliveryDate: DateTime.now(),
      timeSlot: '12:00 PM - 12:30 PM',
      tokenNumber: 'TKN001',
      status: OrderStatus.pending,
      totalAmount: 70.0,
    ),
    Order(
      id: 'ORD002',
      studentName: 'Priya Patel',
      studentRollNo: '2021CS002',
      studentEmail: 'priya@college.edu',
      item: MenuItem(
        id: '1',
        name: 'Simple Thali',
        price: 50.0,
        description: 'Dal, Rice, 2 Roti, Sabzi, Salad',
        emoji: '🍛',
      ),
      quantity: 1,
      orderDate: DateTime.now().subtract(const Duration(hours: 3)),
      deliveryDate: DateTime.now(),
      timeSlot: '12:30 PM - 1:00 PM',
      tokenNumber: 'TKN002',
      status: OrderStatus.prepared,
      totalAmount: 50.0,
    ),
    Order(
      id: 'ORD003',
      studentName: 'Amit Kumar',
      studentRollNo: '2021CS003',
      studentEmail: 'amit@college.edu',
      item: MenuItem(
        id: '3',
        name: 'Deluxe Thali',
        price: 90.0,
        description: 'Dal, Rice, 4 Roti, Special Sabzi, Raita, Sweet, Papad',
        emoji: '🍲',
      ),
      quantity: 2,
      orderDate: DateTime.now().subtract(const Duration(days: 1)),
      deliveryDate: DateTime.now().subtract(const Duration(days: 1)),
      timeSlot: '1:00 PM - 1:30 PM',
      tokenNumber: 'TKN003',
      status: OrderStatus.completed,
      totalAmount: 180.0,
    ),
  ];

  List<Order> get orders => _orders;

  List<Order> get todayOrders {
    final today = DateTime.now();
    return _orders.where((order) {
      return order.deliveryDate.year == today.year &&
          order.deliveryDate.month == today.month &&
          order.deliveryDate.day == today.day;
    }).toList();
  }

  void updateOrderStatus(String orderId, OrderStatus newStatus) {
    final index = _orders.indexWhere((order) => order.id == orderId);
    if (index != -1) {
      _orders[index] = Order(
        id: _orders[index].id,
        studentName: _orders[index].studentName,
        studentRollNo: _orders[index].studentRollNo,
        studentEmail: _orders[index].studentEmail,
        item: _orders[index].item,
        quantity: _orders[index].quantity,
        orderDate: _orders[index].orderDate,
        deliveryDate: _orders[index].deliveryDate,
        timeSlot: _orders[index].timeSlot,
        tokenNumber: _orders[index].tokenNumber,
        status: newStatus,
        totalAmount: _orders[index].totalAmount,
      );
      notifyListeners();
    }
  }

  // Static Notices
  final List<Notice> _notices = [
    Notice(
      id: 'N001',
      title: 'Holiday Notice',
      message: 'Canteen will remain closed on 20th October due to college festival.',
      date: DateTime.now().subtract(const Duration(days: 2)),
      type: NoticeType.holiday,
    ),
    Notice(
      id: 'N002',
      title: 'New Menu Item',
      message: 'Premium Thali now available! Try our special combo with extra dishes.',
      date: DateTime.now().subtract(const Duration(days: 5)),
      type: NoticeType.menuChange,
    ),
    Notice(
      id: 'N003',
      title: 'Timing Update',
      message: 'Order collection time extended till 3:00 PM from today.',
      date: DateTime.now().subtract(const Duration(days: 1)),
      type: NoticeType.general,
    ),
  ];

  List<Notice> get notices => _notices;

  // Static Vendors
  final List<Vendor> _vendors = [
    Vendor(
      id: 'V001',
      businessName: 'Royal Caterers',
      ownerName: 'Rajesh Kumar',
      email: 'rajesh@royalcaterers.com',
      phone: '+91 9876543210',
      status: VendorStatus.approved,
      applicationDate: DateTime.now().subtract(const Duration(days: 30)),
    ),
    Vendor(
      id: 'V002',
      businessName: 'Tasty Bites',
      ownerName: 'Sunita Devi',
      email: 'sunita@tastybites.com',
      phone: '+91 9876543211',
      status: VendorStatus.pending,
      applicationDate: DateTime.now().subtract(const Duration(days: 5)),
    ),
  ];

  List<Vendor> get vendors => _vendors;

  void updateVendorStatus(String vendorId, VendorStatus newStatus) {
    final index = _vendors.indexWhere((vendor) => vendor.id == vendorId);
    if (index != -1) {
      _vendors[index] = Vendor(
        id: _vendors[index].id,
        businessName: _vendors[index].businessName,
        ownerName: _vendors[index].ownerName,
        email: _vendors[index].email,
        phone: _vendors[index].phone,
        status: newStatus,
        applicationDate: _vendors[index].applicationDate,
      );
      notifyListeners();
    }
  }
}