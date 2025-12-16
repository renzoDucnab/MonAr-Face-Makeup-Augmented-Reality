import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'login_screen.dart';
import 'otp_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstnameController = TextEditingController();
  final _lastnameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final AuthService _authService = AuthService();

  bool _isPasswordVisible = false;
  bool _isLoading = false;

  String _generalError = "";
  Map<String, dynamic> _fieldErrors = {};

  Future<void> _register() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      _generalError = "";
      _fieldErrors = {};
    });

    final result = await _authService.register(
      _firstnameController.text.trim(),
      _lastnameController.text.trim(),
      _emailController.text.trim(),
      _passwordController.text.trim(),
      _confirmPasswordController.text.trim(),
    );

    setState(() => _isLoading = false);

    if (result["success"]) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Registered! Check your email for OTP.")),
      );
      if (result["success"]) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
              builder: (_) => OtpScreen(
                  email: _emailController.text.trim(),
                  userName: _firstnameController.text.trim())),
        );
      }
    } else {
      setState(() {
        _generalError = result["message"] ?? "Registration failed.";
        if (result["errors"] != null && result["errors"] is Map) {
          _fieldErrors = result["errors"];
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 119, 13, 135),
      appBar: AppBar(
        title: const Text("Register Account"),
        backgroundColor:
            const Color.fromARGB(255, 119, 13, 135), // Match body color
        elevation: 0, // Optional: removes shadow for seamless look
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            padding: const EdgeInsets.all(32),
            constraints: const BoxConstraints(maxWidth: 400),
            child: _buildForm(),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildTextField(
            controller: _firstnameController,
            label: "Firstname",
            icon: Icons.person,
            validator: (value) =>
                value == null || value.isEmpty ? 'Enter firstname' : null,
            errorKey: "firstname",
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _lastnameController,
            label: "Lastname",
            icon: Icons.person_outline,
            validator: (value) =>
                value == null || value.isEmpty ? 'Enter lastname' : null,
            errorKey: "lastname",
          ),
          const SizedBox(height: 16),
          _buildTextField(
            controller: _emailController,
            label: "Email",
            icon: Icons.mail,
            keyboardType: TextInputType.emailAddress,
            validator: (value) =>
                value == null || value.isEmpty ? 'Enter email address' : null,
            errorKey: "email",
          ),
          const SizedBox(height: 16),
          _buildPasswordField(),
          const SizedBox(height: 16),
          _buildConfirmPasswordField(),
          const SizedBox(height: 20),

          // Register button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _register,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.purple,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    )
                  : const Text(
                      "Register",
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ),

          // General error message
          if (_generalError.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _generalError,
              style: const TextStyle(color: Colors.red, fontSize: 14),
              textAlign: TextAlign.center,
            ),
          ],

          const SizedBox(height: 16),
          TextButton(
            onPressed: () {
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              );
            },
            child: const Text(
              "Already have an account? Login",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  // Generic text field with error handling
  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required String? Function(String?) validator,
    String? errorKey,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          style: const TextStyle(color: Colors.white),
          decoration: _inputDecoration(label, icon),
        ),
        if (errorKey != null &&
            _fieldErrors.containsKey(errorKey) &&
            _fieldErrors[errorKey] is List)
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Text(
              (_fieldErrors[errorKey] as List).join(", "),
              style: const TextStyle(color: Colors.red, fontSize: 13),
            ),
          ),
      ],
    );
  }

  Widget _buildPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _passwordController,
          obscureText: !_isPasswordVisible,
          style: const TextStyle(color: Colors.white),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Enter password';
            }
            if (value.length < 4) {
              return 'Password must be at least 4 characters';
            }
            return null;
          },
          decoration: _inputDecoration("Password", Icons.lock).copyWith(
            suffixIcon: IconButton(
              icon: Icon(
                _isPasswordVisible ? Icons.visibility_off : Icons.visibility,
                color: Colors.white,
              ),
              onPressed: () =>
                  setState(() => _isPasswordVisible = !_isPasswordVisible),
            ),
          ),
        ),
        if (_fieldErrors.containsKey("password"))
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Text(
              (_fieldErrors["password"] as List).join(", "),
              style: const TextStyle(color: Colors.red, fontSize: 13),
            ),
          ),
      ],
    );
  }

  Widget _buildConfirmPasswordField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextFormField(
          controller: _confirmPasswordController,
          obscureText: true,
          style: const TextStyle(color: Colors.white),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Confirm your password';
            }
            if (value != _passwordController.text) {
              return 'Passwords do not match';
            }
            return null;
          },
          decoration: _inputDecoration("Confirm Password", Icons.lock_outline),
        ),
        if (_fieldErrors.containsKey("password_confirmation"))
          Padding(
            padding: const EdgeInsets.only(top: 4, left: 8),
            child: Text(
              (_fieldErrors["password_confirmation"] as List).join(", "),
              style: const TextStyle(color: Colors.red, fontSize: 13),
            ),
          ),
      ],
    );
  }

  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      hintText: "Enter $label",
      prefixIcon: Icon(icon, color: Colors.white),
      border: const OutlineInputBorder(),
      enabledBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: Colors.white),
      ),
      focusedBorder: const OutlineInputBorder(
        borderSide: BorderSide(color: Colors.white, width: 2),
      ),
      labelStyle: const TextStyle(color: Colors.white),
      hintStyle: const TextStyle(color: Colors.white70),
    );
  }
}
