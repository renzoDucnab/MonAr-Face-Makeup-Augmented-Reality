import 'package:flutter/material.dart';
import '../../services/auth_service.dart';

// Seller Account Request Page
class SellerAccountRequestPage extends StatefulWidget {
  const SellerAccountRequestPage({super.key});

  @override
  State<SellerAccountRequestPage> createState() =>
      _SellerAccountRequestPageState();
}

class _SellerAccountRequestPageState extends State<SellerAccountRequestPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _companyController = TextEditingController();

  final AuthService _authService = AuthService();
  bool _isSubmitting = false;

  Map<String, dynamic>? _backendErrors;

  void _submitForm() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isSubmitting = true;
      _backendErrors = null;
    });

    final result = await _authService.submitSellerRequest(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      company: _companyController.text.trim(),
    );

    setState(() => _isSubmitting = false);

    if (result['success']) {
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text("Request Submitted"),
          content:
              const Text("Please check your email for your account password."),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context); // close dialog
                Navigator.pop(context); // go back
              },
              child: const Text("OK"),
            ),
          ],
        ),
      );
    } else {
      // Show backend validation errors
      setState(() {
        _backendErrors = result['errors'];
      });
      final errorMsg = result['message'] ?? 'Something went wrong';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMsg)),
      );
    }
  }

  String? _fieldError(String fieldName) {
    if (_backendErrors == null) return null;
    final err = _backendErrors![fieldName];
    if (err != null && err is List && err.isNotEmpty) return err[0];
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Request Seller Account")),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: "Name",
                  errorText: _fieldError('name'),
                ),
                validator: (val) =>
                    val == null || val.isEmpty ? "Enter your name" : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _emailController,
                decoration: InputDecoration(
                  labelText: "Email",
                  errorText: _fieldError('email'),
                ),
                keyboardType: TextInputType.emailAddress,
                validator: (val) {
                  if (val == null || val.isEmpty) return "Enter your email";
                  if (!RegExp(r"^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$")
                      .hasMatch(val)) return "Enter a valid email";
                  return null;
                },
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _companyController,
                decoration: InputDecoration(
                  labelText: "Company",
                  errorText: _fieldError('company'),
                ),
                validator: (val) =>
                    val == null || val.isEmpty ? "Enter your company" : null,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submitForm,
                  child: _isSubmitting
                      ? const CircularProgressIndicator(
                          color: Colors.white,
                        )
                      : const Text("Submit"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
