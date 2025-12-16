import 'package:flutter/material.dart';
import '../services/order_service.dart';

class OrderProvider extends ChangeNotifier {
  final OrderService _orderService = OrderService();
  String? _token;
  int _noticationCount = 0;

  int get noticationCount => _noticationCount;

  void setToken(String token) {
    _token = token;
    loadNotificationCount();
  }

  Future<void> loadNotificationCount() async {
    if (_token == null) return;
    try {
      final result = await _orderService.getNotificationCount(_token!);
      if (result['success'] == true) {
        _noticationCount = result['count'] ?? 0;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error loading notification count: $e");
    }
  }

  void incrementNotication(int qty) {
    _noticationCount += qty;
    notifyListeners();
  }
}
