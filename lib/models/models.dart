class MenuItem {
  final String id;
  final String name;
  final double price;
  final String description;
  final String emoji;

  MenuItem({
    required this.id,
    required this.name,
    required this.price,
    required this.description,
    required this.emoji,
  });
}

class Order {
  final String id;
  final String studentName;
  final String studentRollNo;
  final String studentEmail;
  final MenuItem item;
  final int quantity;
  final DateTime orderDate;
  final DateTime deliveryDate;
  final String timeSlot;
  final String tokenNumber;
  final OrderStatus status;
  final double totalAmount;

  Order({
    required this.id,
    required this.studentName,
    required this.studentRollNo,
    required this.studentEmail,
    required this.item,
    required this.quantity,
    required this.orderDate,
    required this.deliveryDate,
    required this.timeSlot,
    required this.tokenNumber,
    required this.status,
    required this.totalAmount,
  });
}

enum OrderStatus {
  pending,
  prepared,
  delivered,
  completed,
}

class Student {
  final String id;
  final String name;
  final String rollNo;
  final String email;
  final String phone;
  final DateTime registrationDate;

  Student({
    required this.id,
    required this.name,
    required this.rollNo,
    required this.email,
    required this.phone,
    required this.registrationDate,
  });
}

class Vendor {
  final String id;
  final String businessName;
  final String ownerName;
  final String email;
  final String phone;
  final VendorStatus status;
  final DateTime applicationDate;

  Vendor({
    required this.id,
    required this.businessName,
    required this.ownerName,
    required this.email,
    required this.phone,
    required this.status,
    required this.applicationDate,
  });
}

enum VendorStatus {
  pending,
  approved,
  rejected,
  suspended,
}

class Notice {
  final String id;
  final String title;
  final String message;
  final DateTime date;
  final NoticeType type;

  Notice({
    required this.id,
    required this.title,
    required this.message,
    required this.date,
    required this.type,
  });
}

enum NoticeType {
  general,
  holiday,
  menuChange,
  urgent,
}