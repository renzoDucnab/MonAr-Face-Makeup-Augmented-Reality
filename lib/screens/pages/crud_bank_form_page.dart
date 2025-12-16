import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../services/bank_service.dart';

class BankFormPage extends StatefulWidget {
  final String token;
  final Map<String, dynamic>? bank;

  const BankFormPage({super.key, required this.token, this.bank});

  @override
  State<BankFormPage> createState() => _BankFormPageState();
}

class _BankFormPageState extends State<BankFormPage> {
  final _formKey = GlobalKey<FormState>();
  late BankService _bankService;

  final TextEditingController _bankNameController = TextEditingController();
  final TextEditingController _accountNameController = TextEditingController();
  final TextEditingController _accountNumberController =
      TextEditingController();
  String _status = "active";
  File? _qrImage;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _bankService = BankService(token: widget.token);

    if (widget.bank != null) {
      final b = widget.bank!;
      _bankNameController.text = b['bank_name'] ?? '';
      _accountNameController.text = b['account_name'] ?? '';
      _accountNumberController.text = b['account_number'] ?? '';
      _status = b['status'] ?? 'active';
    }
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) setState(() => _qrImage = File(pickedFile.path));
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final result = widget.bank == null
        ? await _bankService.addBank(
            bankName: _bankNameController.text.trim(),
            accountName: _accountNameController.text.trim(),
            accountNumber: _accountNumberController.text.trim(),
            status: _status,
            qrImage: _qrImage,
          )
        : await _bankService.updateBank(
            id: widget.bank!['id'],
            bankName: _bankNameController.text.trim(),
            accountName: _accountNameController.text.trim(),
            accountNumber: _accountNumberController.text.trim(),
            status: _status,
            qrImage: _qrImage,
          );

    setState(() => _isLoading = false);

    if (result['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Bank saved successfully!")));
      Navigator.pop(context, true);
    } else {
      // Handle validation errors returned from Laravel
      if (result['message'] is Map) {
        Map<String, dynamic> errors = result['message'];
        errors.forEach((field, messages) {
          final msg = messages is List ? messages.join(', ') : messages;
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text("$field: $msg")));
        });
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(result['message'] ?? "Failed")));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUpdate = widget.bank != null;
    return Scaffold(
      appBar: AppBar(title: Text(isUpdate ? "Update Bank" : "Add Bank")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(children: [
                  GestureDetector(
                    onTap: _pickImage,
                    child: Container(
                      width: 150,
                      height: 150,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey),
                        borderRadius: BorderRadius.circular(8),
                        image: _qrImage != null
                            ? DecorationImage(
                                image: FileImage(_qrImage!), fit: BoxFit.cover)
                            : widget.bank?['qr_code'] != null
                                ? DecorationImage(
                                    image:
                                        NetworkImage(widget.bank!['qr_code']),
                                    fit: BoxFit.cover)
                                : null,
                      ),
                      child: _qrImage == null && widget.bank?['qr_code'] == null
                          ? const Center(child: Text("Tap to select QR"))
                          : null,
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: _bankNameController,
                    decoration: const InputDecoration(labelText: "Bank Name"),
                    validator: (val) =>
                        val == null || val.isEmpty ? "Required" : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _accountNameController,
                    decoration:
                        const InputDecoration(labelText: "Account Name"),
                    validator: (val) =>
                        val == null || val.isEmpty ? "Required" : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _accountNumberController,
                    decoration:
                        const InputDecoration(labelText: "Account Number"),
                    validator: (val) =>
                        val == null || val.isEmpty ? "Required" : null,
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: _status,
                    items: const [
                      DropdownMenuItem(value: "active", child: Text("Active")),
                      DropdownMenuItem(
                          value: "inactive", child: Text("Inactive")),
                    ],
                    onChanged: (val) =>
                        setState(() => _status = val ?? "active"),
                    decoration: const InputDecoration(labelText: "Status"),
                  ),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                    onPressed: _submit,
                    icon: const Icon(Icons.save),
                    label: Text(isUpdate ? "Update" : "Add Bank"),
                    style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50)),
                  ),
                ]),
              ),
            ),
    );
  }
}
