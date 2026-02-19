class ApiConstants {
  // Base URL
  static const String baseUrl = 'https://spit-canteen.vercel.app/api';

  // Auth Endpoints
  static const String studentLogin = '/auth/student/login';
  static const String vendorLogin = '/auth/vendor/login';
  static const String adminLogin = '/auth/admin/login';
  static const String studentRegister = '/auth/student/register';
  static const String vendorChangePassword = '/auth/vendor/change-password';

  // Menu Endpoints
  static const String menu = '/menu';
  static String menuItem(int menuId) => '/menu/$menuId';

  // Vendor Order Endpoints
  static const String vendorOrdersToday = '/vendor/orders/today';
  static const String vendorOrdersHistory = '/vendor/orders/history';
  static String updateOrderStatus(int orderId) => '/orders/$orderId/status';

  // Student Order Endpoints
  static const String orders = '/orders';
  static const String myOrders = '/orders/my-orders';
  static String singleOrder(int orderId) => '/orders/$orderId';

  // Vendor Management Endpoints
  static const String vendors = '/vendors';
  static String vendorDetails(int vendorId) => '/vendors/$vendorId';

  // Student Management Endpoints
  static const String students = '/students';
  static String studentDetails(int studentId) => '/students/$studentId';

  // Notices & Notifications Endpoints
  static const String notices = '/notices';
  static const String myNotifications = '/notifications/my-notifications';
  static String markNotificationRead(int notificationId) =>
      '/notifications/$notificationId/read';
  static const String markAllNotificationsRead = '/notifications/mark-all-read';

  // Analytics Endpoints
  static const String dashboardStats = '/analytics/dashboard';
  static const String revenueAnalytics = '/analytics/revenue';
  static const String popularItems = '/analytics/popular-items';
  static const String generateReport = '/reports/generate';
}