import 'package:flutter/material.dart';
import '../../services/order_service.dart';
import 'package:intl/intl.dart';

class PendingOrderPage extends StatefulWidget {
  final String token;
  const PendingOrderPage({super.key, required this.token});

  @override
  State<PendingOrderPage> createState() => _PendingOrderPageState();
}

class _PendingOrderPageState extends State<PendingOrderPage> {
  late final OrderService _orderService;
  bool _isLoading = true;
  List<Order> _orders = [];

  @override
  void initState() {
    super.initState();
    _orderService = OrderService();
    _fetchPendingOrders();
  }

  Future<void> _fetchPendingOrders() async {
    setState(() => _isLoading = true);
    try {
      final data = await _orderService.fetchPendingOrders(widget.token);
      setState(() {
        _orders = data.map((json) => Order.fromJson(json)).toList();
      });
    } catch (e) {
      debugPrint("Error fetching orders: $e");
      setState(() => _orders = []);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _markAsReceived(int orderId) async {
    try {
      final result = await _orderService.markOrderAsReceived(
        token: widget.token,
        orderId: orderId,
      );

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Marked as received payment")),
        );
        _fetchPendingOrders();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? "Failed")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }

  Future<void> _markAsCancelled(int orderId) async {
    try {
      final result = await _orderService.markOrderAsCancelled(
        token: widget.token,
        orderId: orderId,
      );

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Marked as cancelled payment")),
        );
        _fetchPendingOrders();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(result['message'] ?? "Failed")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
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
                  Image.network(order.proofPayment!,
                      height: 200,
                      fit: BoxFit.contain,
                      errorBuilder: (_, __, ___) =>
                          const Text("Proof image not available")),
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
      appBar: AppBar(title: const Text("Pending Orders")),
      body: _orders.isEmpty
          ? const Center(child: Text("No pending orders"))
          : ListView.builder(
              itemCount: _orders.length,
              itemBuilder: (_, index) {
                final order = _orders[index];
                return Card(
                  margin:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10)),
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text("Order #${order.formattedId}",
                            style: const TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 16)),
                        const SizedBox(height: 6),
                        _buildLabel("Customer", order.customerName),
                        _buildLabel("Bank", order.bankName),
                        _buildLabel("Amount",
                            "₱${order.paymentAmount.toStringAsFixed(2)}"),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            OutlinedButton.icon(
                              onPressed: () => _showDetails(order),
                              icon: const Icon(Icons.info_outline),
                              label: const Text("Details"),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _markAsReceived(order.id),
                              icon: const Icon(Icons.check_circle),
                              label: const Text("Received"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                foregroundColor: Colors.white,
                              ),
                            ),
                            ElevatedButton.icon(
                              onPressed: () => _markAsCancelled(order.id),
                              icon: const Icon(Icons.money_off_csred),
                              label: const Text("Cancel"),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.red,
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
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
