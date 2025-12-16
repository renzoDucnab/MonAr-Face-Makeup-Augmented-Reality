import 'package:flutter/material.dart';
import '../../services/order_service.dart';
import 'package:intl/intl.dart';

class CompletedOrderPage extends StatefulWidget {
  final String token;
  const CompletedOrderPage({super.key, required this.token});

  @override
  State<CompletedOrderPage> createState() => _CompletedOrderPageState();
}

class _CompletedOrderPageState extends State<CompletedOrderPage> {
  late final OrderService _orderService;
  bool _isLoading = true;
  List<Order> _orders = [];
  List<Order> _filteredOrders = [];
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _orderService = OrderService();
    _fetchCompletedOrders();
  }

  Future<void> _fetchCompletedOrders() async {
    setState(() => _isLoading = true);
    try {
      final data = await _orderService.fetchCompletedOrders(widget.token);
      final completedOrders = data
          .map((json) => Order.fromJson(json))
          .where((order) => order.status.toLowerCase() == 'completed')
          .toList();
      setState(() {
        _orders = completedOrders;
        _filteredOrders = completedOrders;
      });
    } catch (e) {
      debugPrint("Error fetching orders: $e");
      setState(() {
        _orders = [];
        _filteredOrders = [];
      });
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _filterOrders(String query) {
    final filtered = _orders.where((order) {
      final lowerQuery = query.toLowerCase();
      return order.customerName.toLowerCase().contains(lowerQuery) ||
          order.bankName.toLowerCase().contains(lowerQuery) ||
          order.formattedId.toLowerCase().contains(lowerQuery);
    }).toList();

    setState(() {
      _searchQuery = query;
      _filteredOrders = filtered;
    });
  }

  void _showDetails(Order order) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Order #${order.formattedId}",
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            const SizedBox(height: 12),
            _buildLabel("Customer", order.customerName),
            _buildLabel("Bank", order.bankName),
            _buildLabel(
                "Payment Amount", "₱${order.paymentAmount.toStringAsFixed(2)}"),
            _buildLabel("Transaction UUID", order.transactionUuid),
            _buildLabel("Status", order.status),
            const SizedBox(height: 12),
            if (order.proofPayment != null)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Proof Payment",
                      style: TextStyle(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Image.network(
                    order.proofPayment!,
                    height: 200,
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) =>
                        const Text("Proof image not available"),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Close"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text("$label: ", style: const TextStyle(fontWeight: FontWeight.bold)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Completed Orders")),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: TextField(
              decoration: const InputDecoration(
                labelText: "Search Orders",
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: _filterOrders,
            ),
          ),
          Expanded(
            child: _filteredOrders.isEmpty
                ? const Center(child: Text("No completed orders found"))
                : ListView.builder(
                    itemCount: _filteredOrders.length,
                    itemBuilder: (_, index) {
                      final order = _filteredOrders[index];
                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10)),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text("Order #${order.formattedId}",
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16)),
                              const SizedBox(height: 6),
                              _buildLabel("Customer", order.customerName),
                              _buildLabel("Bank", order.bankName),
                              _buildLabel("Amount",
                                  "₱${order.paymentAmount.toStringAsFixed(2)}"),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () => _showDetails(order),
                                icon: const Icon(Icons.info_outline),
                                label: const Text("Show Details"),
                              ),
                            ],
                          ),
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

// Order model
class Order {
  final int id;
  final String formattedId;
  final String customerName;
  final String bankName;
  final double paymentAmount;
  final String transactionUuid;
  final String status;
  final String? proofPayment;

  Order({
    required this.id,
    required this.formattedId,
    required this.customerName,
    required this.bankName,
    required this.paymentAmount,
    required this.transactionUuid,
    required this.status,
    this.proofPayment,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    final dateString = DateFormat('yyyyMMdd').format(now); // Ymd
    final rawId = json['id'] ?? 0;
    final paddedId = rawId.toString().padLeft(3, '0');
    final formattedId = '$dateString$paddedId';

    return Order(
      id: rawId,
      formattedId: formattedId,
      customerName: json['user']?['name'] ?? 'Unknown',
      bankName: json['bank']?['bank_name'] ?? 'Unknown Bank',
      paymentAmount: double.tryParse(json['payment_amount'].toString()) ?? 0.0,
      transactionUuid: json['transction_uuid'] ?? '',
      status: json['status'] ?? '',
      proofPayment: json['proof_payment'],
    );
  }
}
