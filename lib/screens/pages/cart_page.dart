import 'package:flutter/material.dart';
import '../../services/cart_service.dart';
import 'checkout_page.dart';

class CartPage extends StatefulWidget {
  final String token;
  final String userName;

  final Function(int)? onCartUpdated; // callback to refresh cart count

  const CartPage(
      {super.key,
      required this.token,
      required this.userName,
      this.onCartUpdated});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final CartService _cartService = CartService();
  List<Map<String, dynamic>> cartItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadCartItems();
  }

  Future<void> _loadCartItems() async {
    setState(() => _isLoading = true);
    try {
      final data = await _cartService.getCartItems(widget.token);
      setState(() {
        cartItems = List<Map<String, dynamic>>.from(data);
      });
      _updateCartCount();
    } catch (e) {
      debugPrint("Error loading cart items: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to load cart items")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _updateCartCount() {
    if (widget.onCartUpdated != null) {
      final newCount = cartItems.fold<int>(
          0, (sum, item) => sum + (item['quantity'] as int));
      widget.onCartUpdated!(newCount);
    }
  }

  void _updateTotals() {
    setState(() {}); // triggers rebuild so totalPrice recalculates
  }

  Future<void> _increaseQuantity(int index) async {
    final item = cartItems[index];
    final newQuantity = (item['quantity'] as int) + 1;
    try {
      await _cartService.updateQuantity(
          token: widget.token,
          productId: item['product']['id'],
          quantity: newQuantity);
      setState(() {
        cartItems[index]['quantity'] = newQuantity;
      });
      _updateCartCount();
      _updateTotals();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to update quantity")),
      );
    }
  }

  Future<void> _decreaseQuantity(int index) async {
    final item = cartItems[index];
    final currentQuantity = item['quantity'] as int;
    if (currentQuantity <= 1) return;

    final newQuantity = currentQuantity - 1;
    try {
      await _cartService.updateQuantity(
          token: widget.token,
          productId: item['product']['id'],
          quantity: newQuantity);
      setState(() {
        cartItems[index]['quantity'] = newQuantity;
      });
      _updateCartCount();
      _updateTotals();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to update quantity")),
      );
    }
  }

  Future<void> _removeItem(int index) async {
    final item = cartItems[index];
    try {
      await _cartService.deleteCartItem(
          token: widget.token, productId: item['product']['id']);
      setState(() {
        cartItems.removeAt(index);
      });
      _updateCartCount();
      _updateTotals();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to remove item")),
      );
    }
  }

  double get totalPrice {
    return cartItems.fold(0.0, (sum, cartItem) {
      final price = double.tryParse(cartItem['product']['price'].toString()) ??
          0.0; // ✅ nested
      final quantity = cartItem['quantity'] ?? 1;
      return sum + price * quantity;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Cart")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : cartItems.isEmpty
              ? const Center(child: Text("Your cart is empty"))
              : Column(
                  children: [
                    Expanded(
                      child: ListView.builder(
                        padding: const EdgeInsets.all(12),
                        itemCount: cartItems.length,
                        itemBuilder: (context, index) {
                          final item = cartItems[index];
                          final price = double.tryParse(
                                  item['product']['price'].toString()) ??
                              0.0;
                          final qty = item['quantity'] ?? 1;
                          return Card(
                            margin: const EdgeInsets.symmetric(vertical: 8),
                            child: ListTile(
                              leading: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  item['product']['image'] ??
                                      'https://via.placeholder.com/50',
                                  width: 50,
                                  height: 50,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(
                                    Icons.shopping_bag,
                                    size: 36,
                                    color: Colors.purple,
                                  ),
                                ),
                              ),
                              title: Text(item['product']['name'],
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold)),
                              subtitle: Text(
                                  "₱${price.toStringAsFixed(2)} x $qty = ₱${(price * qty).toStringAsFixed(2)}"),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    icon:
                                        const Icon(Icons.remove_circle_outline),
                                    onPressed: () => _decreaseQuantity(index),
                                  ),
                                  Text("$qty",
                                      style: const TextStyle(fontSize: 16)),
                                  IconButton(
                                    icon: const Icon(Icons.add_circle_outline),
                                    onPressed: () => _increaseQuantity(index),
                                  ),
                                  IconButton(
                                    icon: const Icon(Icons.delete,
                                        color: Colors.red),
                                    onPressed: () => _removeItem(index),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade200,
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(16)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text("Total: ₱${totalPrice.toStringAsFixed(2)}",
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          const SizedBox(height: 10),
                          ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.purple,
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            onPressed: () {
                              if (cartItems.isEmpty) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                      content: Text("Your cart is empty")),
                                );
                                return;
                              }
                              // Navigate to CheckoutPage and pass the token
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => CheckoutPage(
                                      token: widget.token,
                                      userName: widget.userName),
                                ),
                              );
                            },
                            child: const Text(
                              "Proceed to Checkout",
                              style: TextStyle(fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                    )
                  ],
                ),
    );
  }
}
