import 'package:cloud_firestore/cloud_firestore.dart';

import 'cart_item_model.dart';

class OrderModel {
  const OrderModel({
    required this.orderId,
    required this.userId,
    required this.userEmail,
    required this.customerName,
    required this.deliveryName,
    required this.phone,
    required this.address,
    required this.items,
    required this.subtotal,
    required this.deliveryFee,
    required this.total,
    required this.paymentMethod,
    required this.status,
    required this.createdAt,
    this.cancelledAt,
    this.updatedAt,
  });

  final String orderId;
  final String userId;
  final String userEmail;
  final String customerName;
  final String deliveryName;
  final String phone;
  final String address;
  final List<CartItemModel> items;
  final double subtotal;
  final double deliveryFee;
  final double total;
  final String paymentMethod;
  final String status;
  final DateTime createdAt;
  final DateTime? cancelledAt;
  final DateTime? updatedAt;

  factory OrderModel.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data() ?? <String, dynamic>{};
    return OrderModel(
      orderId: _stringValue(data['orderId'], fallback: document.id),
      userId: _stringValue(data['userId']),
      userEmail: _stringValue(data['userEmail']),
      customerName: _stringValue(
        data['customerName'],
        fallback: _stringValue(data['deliveryName']),
      ),
      deliveryName: _stringValue(
        data['deliveryName'],
        fallback: _stringValue(data['customerName']),
      ),
      phone: _stringValue(data['phone']),
      address: _stringValue(data['address']),
      items: _parseItems(data['items']),
      subtotal: _doubleValue(data['subtotal']),
      deliveryFee: _doubleValue(data['deliveryFee']),
      total: _doubleValue(data['total']),
      paymentMethod:
          _stringValue(data['paymentMethod'], fallback: 'Cash on Delivery'),
      status: _stringValue(data['status'], fallback: 'Pending'),
      createdAt: _dateTimeValue(data['createdAt']),
      cancelledAt: _nullableDateTimeValue(data['cancelledAt']),
      updatedAt: _nullableDateTimeValue(data['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'orderId': orderId,
      'userId': userId,
      'userEmail': userEmail,
      'customerName': customerName,
      'deliveryName': deliveryName,
      'phone': phone,
      'address': address,
      'items': items.map((item) => item.toMap()).toList(),
      'subtotal': subtotal,
      'deliveryFee': deliveryFee,
      'total': total,
      'paymentMethod': paymentMethod,
      'status': status,
      'createdAt': createdAt,
      'cancelledAt': cancelledAt,
      'updatedAt': updatedAt,
    };
  }

  static List<CartItemModel> _parseItems(Object? items) {
    if (items is List) {
      return items
          .map((item) {
            if (item is Map<String, dynamic>) {
              return CartItemModel.fromMap(item);
            }
            if (item is Map) {
              return CartItemModel.fromMap(
                  item.cast<String, dynamic>());
            }
            return null;
          })
          .whereType<CartItemModel>()
          .toList();
    }
    return const [];
  }

  static String _stringValue(Object? value, {String fallback = ''}) {
    if (value == null) return fallback;
    final parsed = value.toString();
    return parsed.isEmpty ? fallback : parsed;
  }

  static double _doubleValue(Object? value, {double fallback = 0}) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static DateTime _dateTimeValue(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return DateTime.now();
  }

  static DateTime? _nullableDateTimeValue(Object? value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return null;
  }
}
