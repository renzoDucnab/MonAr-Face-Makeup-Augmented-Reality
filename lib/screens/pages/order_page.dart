import 'package:flutter/material.dart';
import '../../services/order_service.dart';
import 'package:intl/intl.dart';

class OrderPage extends StatefulWidget {
  final String token;

  const OrderPage({super.key, required this.token});

  @override
  State<OrderPage> createState() => _OrderPageState();
}

class _OrderPageState extends State<OrderPage> {
  final OrderService _orderService = OrderService();
  List<Map<String, dynamic>> orders = [];
  List<Map<String, dynamic>> filteredOrders = [];
  bool _isLoading = true;
  String searchQuery = "";

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);
    try {
      final data = await _orderService.fetchOrders(widget.token);
      orders = List<Map<String, dynamic>>.from(data);
      _applySearch();
    } catch (e) {
      debugPrint("Error loading orders: $e");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Failed to load orders")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _applySearch() {
    if (searchQuery.isEmpty) {
      filteredOrders = orders;
    } else {
      final query = searchQuery.toLowerCase();
      filteredOrders = orders.where((order) {
        final items = order['items'] as List<dynamic>? ?? [];
        final itemNames = items
            .map((i) => i['product']['name']?.toString().toLowerCase() ?? '')
            .join(' ');
        final status = (order['status'] ?? '').toString().toLowerCase();
        final createdAt = (order['created_at'] ?? '').toString().toLowerCase();
        return itemNames.contains(query) ||
            status.contains(query) ||
            createdAt.contains(query);
      }).toList();
    }
    setState(() {});
  }

  double _parsePrice(dynamic price) {
    if (price is String) return double.tryParse(price) ?? 0.0;
    if (price is num) return price.toDouble();
    return 0.0;
  }

  double get totalPrice {
    return filteredOrders.fold(0.0, (sum, order) {
      final items = order['items'] as List<dynamic>? ?? [];
      return sum +
          items.fold(
              0.0,
              (orderSum, item) =>
                  orderSum +
                  _parsePrice(item['price']) * (item['quantity'] ?? 1));
    });
  }

  void _showOrderDetails(Map<String, dynamic> order) {
    final items = order['items'] as List<dynamic>? ?? [];
    Map<int, int> selectedRatings = {};
    Map<int, TextEditingController> commentControllers = {};
    Map<int, bool> showReviews = {}; // Track review toggle per product

    for (var item in items) {
      final productId = item['product']['id'];
      selectedRatings[productId] = 0;
      commentControllers[productId] = TextEditingController();
      showReviews[productId] = false;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) {
        return StatefulBuilder(builder: (context, setStateModal) {
          return Padding(
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 16,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    items.isNotEmpty
                        ? items[0]['product']['name'] ?? "Order #${order['id']}"
                        : "Order #${order['id']}",
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    "Status: ${order['status'] ?? ''} | Created: ${order['created_at'] != null ? DateFormat('yyyy-MM-dd HH:mm').format(DateTime.parse(order['created_at'])) : ''}",
                  ),
                  const SizedBox(height: 12),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final product = item['product'];
                      final productId = product['id'];
                      final reviews = (item['reviews'] as List<dynamic>?) ?? [];

                      return Card(
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ListTile(
                                leading: Image.network(
                                  product['image'] ??
                                      'https://via.placeholder.com/50',
                                  width: 50,
                                  height: 50,
                                  fit: BoxFit.cover,
                                ),
                                title: Text(product['name'] ?? ''),
                                subtitle: Text(
                                  "₱${_parsePrice(item['price']).toStringAsFixed(2)} x ${item['quantity'] ?? 1}",
                                ),
                                trailing: IconButton(
                                  icon: Icon(
                                    showReviews[productId]!
                                        ? Icons.expand_less
                                        : Icons.expand_more,
                                  ),
                                  onPressed: () {
                                    setStateModal(() {
                                      showReviews[productId] =
                                          !showReviews[productId]!;
                                    });
                                  },
                                ),
                              ),
                              if (showReviews[productId]! && reviews.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8.0, vertical: 4),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: reviews.map((r) {
                                      final rating = r['rating'] ?? 0;
                                      final comment = r['comment'] ?? '';
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 2),
                                        child: Row(
                                          children: [
                                            Row(
                                              children: List.generate(
                                                5,
                                                (i) => Icon(
                                                  i < rating
                                                      ? Icons.star
                                                      : Icons.star_border,
                                                  color: Colors.amber,
                                                  size: 16,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Expanded(child: Text(comment)),
                                          ],
                                        ),
                                      );
                                    }).toList(),
                                  ),
                                ),
                              const Divider(),
                              const Text("Add Review:",
                                  style:
                                      TextStyle(fontWeight: FontWeight.bold)),
                              Row(
                                children: List.generate(
                                  5,
                                  (i) => IconButton(
                                    icon: Icon(
                                      i < selectedRatings[productId]!
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: Colors.amber,
                                    ),
                                    onPressed: () {
                                      setStateModal(() {
                                        selectedRatings[productId] = i + 1;
                                      });
                                    },
                                  ),
                                ),
                              ),
                              TextField(
                                controller: commentControllers[productId],
                                decoration: const InputDecoration(
                                  hintText: "Write your comment...",
                                ),
                                maxLines: null,
                              ),
                              const SizedBox(height: 8),
                              ElevatedButton(
                                onPressed: () async {
                                  final rating = selectedRatings[productId]!;
                                  final comment =
                                      commentControllers[productId]!.text;

                                  if (rating == 0 || comment.isEmpty) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text(
                                              "Please select rating and comment")),
                                    );
                                    return;
                                  }

                                  try {
                                    final result =
                                        await _orderService.submitReview(
                                      token: widget.token,
                                      orderId: order['id'],
                                      productId: productId,
                                      rating: rating,
                                      comment: comment,
                                    );

                                    if (result['success'] == true) {
                                      setStateModal(() {
                                        item['reviews'] = reviews;
                                        item['reviews'].add({
                                          'rating': rating,
                                          'comment': comment,
                                        });
                                        selectedRatings[productId] = 0;
                                        commentControllers[productId]!.clear();
                                      });
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        const SnackBar(
                                            content: Text(
                                                "Review added successfully")),
                                      );
                                    } else {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(result['message'] ??
                                              "Failed to add review"),
                                        ),
                                      );
                                    }
                                  } catch (e) {
                                    debugPrint("Submit review error: $e");
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                              Text("Error submitting review")),
                                    );
                                  }
                                },
                                child: const Text("Submit Review"),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "Order Total: ₱${items.fold(0.0, (sum, item) {
                      final price = _parsePrice(item['price']);
                      final qty = item['quantity'] ?? 1;
                      return sum + price * qty;
                    }).toStringAsFixed(2)}",
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("My Orders")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: TextField(
                    decoration: InputDecoration(
                      hintText: "Search by product, status, date...",
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onChanged: (value) {
                      searchQuery = value;
                      _applySearch();
                    },
                  ),
                ),
                Expanded(
                  child: filteredOrders.isEmpty
                      ? const Center(child: Text("No orders found"))
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: filteredOrders.length,
                          itemBuilder: (context, index) {
                            final order = filteredOrders[index];
                            final items =
                                order['items'] as List<dynamic>? ?? [];
                            final orderTotal = items.fold(
                                0.0,
                                (sum, item) =>
                                    sum +
                                    _parsePrice(item['price']) *
                                        (item['quantity'] ?? 1));

                            final productNames = items.isNotEmpty
                                ? items
                                    .map((i) => i['product']['name'] ?? '')
                                    .join(', ')
                                : "No products";

                            return Card(
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              child: ListTile(
                                title: Text(productNames),
                                subtitle: Text(
                                  "${items.length} items | Status: ${order['status'] ?? ''} | Total: ₱${orderTotal.toStringAsFixed(2)}",
                                ),
                                trailing: const Icon(Icons.arrow_forward),
                                onTap: () {
                                  final status = (order['status'] ?? '')
                                      .toString()
                                      .toLowerCase();
                                  if (status == 'completed') {
                                    // Only allow reviewing completed orders
                                    _showOrderDetails(order);
                                  } else if (status == 'pending') {
                                    // Optional: show a message that order is pending
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content:
                                              Text("Order is still pending.")),
                                    );
                                  } else if (status == 'cancelled') {
                                    // Optional: show a message that order is cancelled
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text("Order is cancelled.")),
                                    );
                                  }
                                },
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}
