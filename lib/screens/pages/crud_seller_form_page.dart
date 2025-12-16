import 'package:flutter/material.dart';
import '../../services/seller_service.dart';

class CrudSellerFormPage extends StatefulWidget {
  final String token;
  final Map<String, dynamic>? seller;

  const CrudSellerFormPage({super.key, required this.token, this.seller});

  @override
  State<CrudSellerFormPage> createState() => _CrudSellerFormPageState();
}

class _CrudSellerFormPageState extends State<CrudSellerFormPage> {
  final _formKey = GlobalKey<FormState>();
  late SellerService _sellerService;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _companyController = TextEditingController();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _sellerService = SellerService(token: widget.token);

    // Prefill fields if updating
    if (widget.seller != null) {
      final s = widget.seller!;
      _nameController.text = s['name'] ?? '';
      _emailController.text = s['email'] ?? '';
      _companyController.text = s['company'] ?? '';
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final company = _companyController.text.trim();

    Map<String, dynamic> result;

    try {
      if (widget.seller == null) {
        // Add new seller
        result = await _sellerService.addSeller(
          name: name,
          email: email,
          password: password.isEmpty ? null : password,
          company: company.isEmpty ? null : company,
        );
      } else {
        // Update existing seller
        result = await _sellerService.updateSeller(
          id: widget.seller!['id'],
          name: name,
          email: email,
          password: password.isEmpty ? null : password,
          company: company.isEmpty ? null : company,
        );
      }
    } catch (e) {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
      return;
    }

    setState(() => _isLoading = false);

    if (result['success']) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(widget.seller == null ? 'Seller added!' : 'Seller updated!'),
        ),
      );
      Navigator.pop(context, true);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(result['message'] ?? 'Failed')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isUpdate = widget.seller != null;

    return Scaffold(
      appBar: AppBar(title: Text(isUpdate ? "Update Seller" : "Add Seller")),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: Column(
                  children: [
                    // Name
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(labelText: "Name"),
                      validator: (val) =>
                          val == null || val.isEmpty ? "Required" : null,
                    ),
                    const SizedBox(height: 16),

                    // Email
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(labelText: "Email"),
                      keyboardType: TextInputType.emailAddress,
                      validator: (val) {
                        if (val == null || val.isEmpty) return "Required";
                        if (!RegExp(r'\S+@\S+\.\S+').hasMatch(val))
                          return "Invalid email";
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Company
                    TextFormField(
                      controller: _companyController,
                      decoration: const InputDecoration(labelText: "Company"),
                    ),
                    const SizedBox(height: 16),

                    // Password
                    TextFormField(
                      controller: _passwordController,
                      decoration: const InputDecoration(labelText: "Password"),
                      obscureText: true,
                      validator: (val) {
                        if (!isUpdate && (val == null || val.isEmpty))
                          return "Required";
                        if (val != null && val.isNotEmpty && val.length < 6)
                          return "Must be at least 6 characters";
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Submit Button
                    ElevatedButton.icon(
                      onPressed: _submit,
                      icon: const Icon(Icons.save),
                      label: Text(isUpdate ? "Update Seller" : "Add Seller"),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
