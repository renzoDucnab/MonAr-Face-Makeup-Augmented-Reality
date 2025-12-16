import 'dart:async';
import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import 'user_screen.dart';
import 'admin_screen.dart';
import 'questionnaire_screen.dart';

class OtpScreen extends StatefulWidget {
  final String email;
  final String userName;

  const OtpScreen({super.key, required this.email, required this.userName});

  @override
  State<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends State<OtpScreen> {
  final List<TextEditingController> _controllers =
      List.generate(6, (_) => TextEditingController());
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  String errorMessage = "";
  bool otpExpired = false;
  Timer? _timer;
  Duration remainingTime = Duration.zero;

  @override
  void initState() {
    super.initState();
    _checkOtpExpiration();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _checkOtpExpiration() async {
    final result = await _authService.checkOtpExpiration(widget.email);
    if (result['success'] == true && result['expires_at'] != null) {
      DateTime expiry = DateTime.parse(result['expires_at']).toLocal();
      setState(() {
        remainingTime = expiry.difference(DateTime.now());
        otpExpired = false;
      });
      _startCountdown();
    } else {
      setState(() {
        otpExpired = true;
        errorMessage = result['message'] ?? "OTP expired";
      });
    }
  }

  void _startCountdown() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (remainingTime.inSeconds > 0) {
            remainingTime -= const Duration(seconds: 1);
          } else {
            otpExpired = true;
            errorMessage = "OTP has expired. Please request a new one.";
            timer.cancel();
          }
        });
      }
    });
  }

  Future<void> _verifyOtp() async {
    if (otpExpired) return;

    final otp = _controllers.map((c) => c.text).join();

    if (otp.length < 6) {
      setState(() => errorMessage = "Enter the 6-digit OTP code");
      return;
    }

    setState(() {
      _isLoading = true;
      errorMessage = "";
    });

    final result = await _authService.verifyOtp(widget.email, otp);

    setState(() => _isLoading = false);

    if (result["success"]) {
      final token = result["token"];
      final user = result["user"];
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("OTP verified! Welcome."),
          duration: Duration(seconds: 2),
        ),
      );
      Future.delayed(const Duration(seconds: 2), () {
        if (!mounted) return;

        if (user["is_qa"] == 0 &&
            user["email_verified_at"] != null &&
            user["role"] == 'user') {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
                builder: (_) => QuestionnaireScreenPage(
                    token: token, userName: widget.userName)),
            (route) => false,
          );
        } else if (user["email_verified_at"] == null &&
            user["role"] == 'user') {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    UserScreen(token: token, userName: widget.userName)),
            (route) => false,
          );
        } else if (user["email_verified_at"] == null &&
            user["role"] == 'admin') {
          Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(builder: (_) => AdminScreen(token: token)),
            (route) => false,
          );
        }
      });
    } else {
      setState(() => errorMessage = result["message"]);
    }
  }

  Future<void> _resendOtp() async {
    setState(() {
      _isLoading = true;
      errorMessage = "";
      otpExpired = false;
    });

    final result = await _authService.resendOtp(widget.email);

    setState(() => _isLoading = false);

    if (result['success'] == true) {
      DateTime expiry = DateTime.parse(result['expires_at']).toLocal();
      setState(() {
        remainingTime = expiry.difference(DateTime.now());
      });
      _startCountdown();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("OTP has been resent!"),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      setState(() {
        otpExpired = true;
        errorMessage = result['message'] ?? "Failed to resend OTP";
      });
    }
  }

  Widget _buildOtpFields() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(6, (index) {
        return SizedBox(
          width: 45,
          child: TextField(
            controller: _controllers[index],
            keyboardType: TextInputType.number,
            maxLength: 1,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 20),
            decoration: const InputDecoration(
              counterText: "",
              enabledBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white),
              ),
              focusedBorder: OutlineInputBorder(
                borderSide: BorderSide(color: Colors.white, width: 2),
              ),
            ),
            onChanged: (value) {
              if (value.isNotEmpty && index < 5) {
                FocusScope.of(context).nextFocus();
              } else if (value.isEmpty && index > 0) {
                FocusScope.of(context).previousFocus();
              }
            },
          ),
        );
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    String countdownText =
        "${remainingTime.inMinutes.remainder(60).toString().padLeft(2, '0')}:${remainingTime.inSeconds.remainder(60).toString().padLeft(2, '0')}";

    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 119, 13, 135),
      body: Center(
        child: Container(
          padding: const EdgeInsets.all(32),
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "OTP Account Verification",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 20),
              _buildOtpFields(),
              const SizedBox(height: 10),
              if (!otpExpired)
                Text(
                  "OTP expires in $countdownText",
                  style: const TextStyle(color: Colors.yellowAccent),
                ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading || otpExpired ? null : _verifyOtp,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.purple,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(
                          valueColor:
                              AlwaysStoppedAnimation<Color>(Colors.white),
                        )
                      : const Text(
                          "Verify OTP",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              if (otpExpired)
                TextButton(
                  onPressed: _isLoading ? null : _resendOtp,
                  child: const Text(
                    "Resend OTP",
                    style: TextStyle(color: Colors.yellowAccent),
                  ),
                ),
              if (errorMessage.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  errorMessage,
                  style: const TextStyle(color: Colors.red, fontSize: 14),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
