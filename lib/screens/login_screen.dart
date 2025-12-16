import 'package:flutter/material.dart';
import 'superadmin_screen.dart';
import 'admin_screen.dart';
import 'user_screen.dart';
import 'otp_screen.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'questionnaire_screen.dart';
import '../services/auth_service.dart';
import 'pages/seller_account_request_page.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final AuthService _authService = AuthService();

  final _scrollController = ScrollController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _isPasswordVisible = false;
  bool _isLoading = false;
  String errorMessage = "";

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(() => _scrollToFocused(_emailFocus));
    _passwordFocus.addListener(() => _scrollToFocused(_passwordFocus));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _scrollToFocused(FocusNode focusNode) {
    if (focusNode.hasFocus) {
      Future.delayed(const Duration(milliseconds: 300), () {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeInOut,
        );
      });
    }
  }

  Future<void> _login() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() {
      _isLoading = true;
      errorMessage = "";
    });

    final currentContext = context;

    final result = await _authService.login(
      _emailController.text.trim(),
      _passwordController.text.trim(),
    );

    if (!mounted) return;

    setState(() => _isLoading = false);

    if (result["success"]) {
      final token = result["token"];
      final user = result["user"];

      if (user["role"] == "superadmin") {
        Navigator.pushReplacement(
          currentContext,
          MaterialPageRoute(builder: (_) => SuperAdminScreen(token: token)),
        );
      } else if (user["role"] == "admin") {
        if (user["email_verified_at"] == null) {
          Navigator.pushReplacement(
            currentContext,
            MaterialPageRoute(
                builder: (_) => OtpScreen(
                    email: _emailController.text.trim(),
                    userName: result["user"]["name"])),
          );
        } else {
          Navigator.pushReplacement(
            currentContext,
            MaterialPageRoute(builder: (_) => AdminScreen(token: token)),
          );
        }
      } else if (user["role"] == "user") {
        if (user["is_qa"] == 0) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (_) => QuestionnaireScreenPage(
                    token: token, userName: result["user"]["name"])),
          );
        } else if (user["email_verified_at"] == null) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
                builder: (_) => OtpScreen(
                    email: _emailController.text.trim(),
                    userName: result["user"]["name"])),
          );
        } else {
          // Navigator.pushReplacement(
          //   currentContext,
          //   MaterialPageRoute(builder: (_) => UserScreen(token: token)),
          // );

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => UserScreen(
                token: result["token"],
                userName: result["user"]["name"],
              ),
            ),
          );
        }
      }
    } else {
      setState(() => errorMessage = result["message"]);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: const Color.fromARGB(255, 119, 13, 135),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            child: isSmallScreen
                ? Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const _Logo(),
                      const SizedBox(height: 20),
                      _buildForm(),
                    ],
                  )
                : Container(
                    padding: const EdgeInsets.all(32),
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Row(
                      children: [
                        const Expanded(child: _Logo()),
                        Expanded(child: Center(child: _buildForm())),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildForm() {
    return Container(
      constraints: const BoxConstraints(maxWidth: 300),
      child: Form(
        key: _formKey,
        child: Column(
          children: [
            // Email
            TextFormField(
              controller: _emailController,
              focusNode: _emailFocus,
              validator: (value) =>
                  value == null || value.isEmpty ? 'Enter email address' : null,
              decoration: const InputDecoration(
                labelText: 'Email',
                hintText: 'Enter your email',
                prefixIcon: Icon(Icons.mail, color: Colors.white),
                border: OutlineInputBorder(),
                enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white)),
                focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white, width: 2)),
                labelStyle: TextStyle(color: Colors.white),
                hintStyle: TextStyle(color: Colors.white70),
              ),
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 16),
            // Password
            TextFormField(
              controller: _passwordController,
              focusNode: _passwordFocus,
              validator: (value) {
                if (value == null || value.isEmpty) return 'Enter password';
                if (value.length < 4)
                  return 'Password must be at least 4 characters';
                return null;
              },
              obscureText: !_isPasswordVisible,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Password',
                hintText: 'Enter your password',
                labelStyle: const TextStyle(color: Colors.white),
                hintStyle: const TextStyle(color: Colors.white70),
                prefixIcon: const Icon(Icons.lock_outline, color: Colors.white),
                border: const OutlineInputBorder(),
                enabledBorder: const OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white)),
                focusedBorder: const OutlineInputBorder(
                    borderSide: BorderSide(color: Colors.white, width: 2)),
                suffixIcon: IconButton(
                  icon: Icon(
                    _isPasswordVisible
                        ? Icons.visibility_off
                        : Icons.visibility,
                    color: Colors.white,
                  ),
                  onPressed: () =>
                      setState(() => _isPasswordVisible = !_isPasswordVisible),
                ),
              ),
            ),
            const SizedBox(height: 16),
            // Forgot Password
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const ForgotPasswordScreen()),
                  );
                },
                child: const Text("Forgot password?",
                    style: TextStyle(color: Colors.white)),
              ),
            ),
            const SizedBox(height: 16),
            // Login Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _login,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                child: _isLoading
                    ? const CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white))
                    : const Text("Login",
                        style: TextStyle(
                            fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            if (errorMessage.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text(errorMessage,
                  style: const TextStyle(color: Colors.red, fontSize: 14)),
            ],
            const SizedBox(height: 20),
            // Register Section
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text("Don’t have an account yet?",
                    style: TextStyle(color: Colors.white70)),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const RegisterScreen()));
                  },
                  child: const Text("Register",
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 30),
            // Seller Section
            Column(
              children: [
                const Text(
                  "Want to be a Seller?",
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const SellerAccountRequestPage()),
                    );
                  },
                  child: const Text(
                    "Request Seller Account",
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 16),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Logo extends StatelessWidget {
  const _Logo();

  @override
  Widget build(BuildContext context) {
    final isSmallScreen = MediaQuery.of(context).size.width < 600;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/logo.png', width: isSmallScreen ? 200 : 300),
        const SizedBox(height: 16),
        Text(
          "Welcome Back!",
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: const Color.fromARGB(255, 245, 236, 249),
              ),
        ),
      ],
    );
  }
}
