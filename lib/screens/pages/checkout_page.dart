import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/cart_service.dart';
import '../../services/bank_service.dart';
import '../../services/order_service.dart';
import '../user_screen.dart';

class CheckoutPage extends StatefulWidget {
  final String token;
  final String userName;
  const CheckoutPage({super.key, required this.token, required this.userName});

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final CartService _cartService = CartService();
  late final BankService _bankService;
  final OrderService _orderService = OrderService();
  final TextEditingController _amountController = TextEditingController();

  bool _isLoading = true;
  bool _isProcessing = false;
  List<dynamic> cartItems = [];
  List<Map<String, dynamic>> banks = [];
  int? selectedBankId;
  File? paymentProof;

  double subtotal = 0.0;
  double vat = 0.0;
  double grandTotal = 0.0;

  @override
  void initState() {
    super.initState();
    _bankService = BankService(token: widget.token);
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    try {
      cartItems = await _cartService.getCartItems(widget.token);
      _recalculateTotals();

      banks = await _bankService.fetchBanks();
      if (banks.isNotEmpty) {
        selectedBankId = banks[0]['id']; // auto select first bank
      }
    } catch (e) {
      debugPrint("Error loading checkout data: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  void _recalculateTotals() {
    subtotal = cartItems.fold(0.0, (total, item) {
      double price =
          double.tryParse(item['product']['price'].toString()) ?? 0.0;
      int qty = item['quantity'] ?? 1;
      return total + price * qty;
    });
    vat = subtotal * 0.12;
    grandTotal = subtotal + vat;

    // Auto-fill the amount input with grand total
    _amountController.text = grandTotal.toStringAsFixed(2);

    setState(() {});
  }

  void _pickProof() async {
    final picker = ImagePicker();
    final XFile? image =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (image != null) {
      setState(() {
        paymentProof = File(image.path);
      });
    }
  }

  Future<void> _sendPayment() async {
    if (selectedBankId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Select a payment method")));
      return;
    }
    if (_amountController.text.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Enter amount")));
      return;
    }
    if (paymentProof == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Upload proof of payment")));
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final paymentAmount = double.tryParse(_amountController.text) ?? 0.0;

      final response = await _orderService.processPayment(
        token: widget.token,
        bankId: selectedBankId!,
        paymentAmount: paymentAmount,
        proofPayment: paymentProof,
      );

      if (response['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Payment processed successfully!")),
        );

        Future.delayed(const Duration(seconds: 1), () {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (context) => UserScreen(
                token: widget.token,
                userName: widget.userName,
                initialIndex: 2, // Products tab
              ),
            ),
            (route) => false,
          );
        });
      } else {
        final errors = response['errors'] ?? {'error': 'Unknown error'};
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Failed to process payment: $errors")),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error processing payment: $e")),
      );
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedBank =
        banks.firstWhere((b) => b['id'] == selectedBankId, orElse: () => {});

    return Scaffold(
      appBar: AppBar(title: const Text("Checkout")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : cartItems.isEmpty
              ? const Center(
                  child: Text(
                      "Your cart is empty. Please visit the product page to shop again."))
              : Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 80),
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            // Cart List
                            ListView.builder(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: cartItems.length,
                              itemBuilder: (context, index) {
                                final item = cartItems[index];
                                double price = double.tryParse(
                                        item['product']['price'].toString()) ??
                                    0.0;
                                int qty = item['quantity'] ?? 1;
                                return Card(
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(12)),
                                  elevation: 2,
                                  margin:
                                      const EdgeInsets.symmetric(vertical: 6),
                                  child: Padding(
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          child: Image.network(
                                            item['product']['image'] ??
                                                'https://via.placeholder.com/70',
                                            width: 70,
                                            height: 70,
                                            fit: BoxFit.cover,
                                          ),
                                        ),
                                        const SizedBox(width: 12),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(item['product']['name'],
                                                  style: const TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 16)),
                                              const SizedBox(height: 4),
                                              Text(
                                                  "₱${price.toStringAsFixed(2)} x $qty = ₱${(price * qty).toStringAsFixed(2)}",
                                                  style: const TextStyle(
                                                      fontSize: 14)),
                                            ],
                                          ),
                                        )
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),

                            const SizedBox(height: 16),
                            // Totals
                            Card(
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12)),
                              color: Colors.grey.shade100,
                              elevation: 1,
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                        "Subtotal: ₱${subtotal.toStringAsFixed(2)}",
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                            fontSize: 16)),
                                    Text(
                                        "VAT (12%): ₱${vat.toStringAsFixed(2)}",
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w500,
                                            fontSize: 16)),
                                    const Divider(height: 20, thickness: 1),
                                    Text(
                                        "Grand Total: ₱${grandTotal.toStringAsFixed(2)}",
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 20,
                                            color: Colors.purple)),
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(height: 16),
                            // Payment Dropdown
                            DropdownButtonFormField<int>(
                              decoration: InputDecoration(
                                labelText: "Select Payment Method",
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                              value: selectedBankId,
                              items: banks
                                  .map((b) => DropdownMenuItem<int>(
                                      value: b['id'],
                                      child: Text(b['bank_name'] ?? '')))
                                  .toList(),
                              onChanged: (value) {
                                setState(() {
                                  selectedBankId = value;
                                });
                              },
                            ),

                            const SizedBox(height: 16),
                            if (selectedBank.isNotEmpty)
                              Card(
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12)),
                                color: Colors.grey.shade50,
                                elevation: 1,
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      Text(selectedBank['bank_name'] ?? '',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 18)),
                                      const SizedBox(height: 4),
                                      Text(selectedBank['account_number'] ?? '',
                                          style: const TextStyle(fontSize: 16)),
                                      const SizedBox(height: 12),
                                      if (selectedBank['qr_code'] != null)
                                        Image.network(selectedBank['qr_code'],
                                            height: 180, fit: BoxFit.contain),
                                    ],
                                  ),
                                ),
                              ),

                            const SizedBox(height: 16),
                            // Amount Input
                            TextField(
                              controller: _amountController,
                              keyboardType:
                                  const TextInputType.numberWithOptions(
                                      decimal: true),
                              decoration: InputDecoration(
                                labelText: "Enter Amount",
                                border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                            const SizedBox(height: 16),
                            // Upload Proof
                            Row(
                              children: [
                                ElevatedButton.icon(
                                  onPressed: _pickProof,
                                  icon: const Icon(Icons.upload_file),
                                  label: const Text("Upload Proof"),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.purple,
                                    shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12)),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                if (paymentProof != null)
                                  Expanded(
                                    child: Text(
                                      "Selected: ${paymentProof!.path.split('/').last}",
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontSize: 16),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 32),
                          ],
                        ),
                      ),
                    ),
                    // Process Payment Button
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: SafeArea(
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.purple,
                              padding: const EdgeInsets.symmetric(vertical: 20),
                              shape: const RoundedRectangleBorder(),
                            ),
                            onPressed: _isProcessing ? null : _sendPayment,
                            child: _isProcessing
                                ? const CircularProgressIndicator(
                                    color: Colors.white)
                                : const Text(
                                    "Process Payment",
                                    style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
