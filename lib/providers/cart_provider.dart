import 'package:flutter/material.dart';
import '../services/cart_service.dart';

class CartProvider extends ChangeNotifier {
  final CartService _cartService = CartService();
  String? _token;
  int _cartCount = 0;

  int get cartCount => _cartCount;

  void setToken(String token) {
    _token = token;
    loadCartCount();
  }

  Future<void> loadCartCount() async {
    if (_token == null) return;
    try {
      final result = await _cartService.getCartCount(_token!);
      if (result['success'] == true) {
        _cartCount = result['count'] ?? 0;
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error loading cart count: $e");
    }
  }

  void incrementCart(int qty) {
    _cartCount += qty;
    notifyListeners();
  }
}
