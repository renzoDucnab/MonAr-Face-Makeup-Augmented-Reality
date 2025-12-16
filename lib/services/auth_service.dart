import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/makeup_cam_provider.dart';
// import 'package:path/path.dart';

class AuthService {
  static const String baseUrl =
      "https://rgptechsolution.net/monar_api/public/api";

  Future<Map<String, dynamic>> login(String email, String password) async {
    final url = Uri.parse("$baseUrl/login");

    try {
      final response = await http.post(
        url,
        headers: {'Accept': 'application/json'},
        body: {'email': email, 'password': password},
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['token'] != null) {
          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString('token', data['token']);

          return {
            "success": true,
            "user": data['user'],
            "token": data['token'],
          };
        }
        return {"success": false, "message": "No token received"};
      }

      if (response.statusCode == 422 && data['errors'] != null) {
        final errors = data['errors'] as Map<String, dynamic>;
        final firstError = errors.values.first[0];
        return {"success": false, "message": firstError};
      }

      return {
        "success": false,
        "message": data['message'] ?? "Invalid credentials or server error",
      };
    } catch (e) {
      return {"success": false, "message": "Connection error: $e"};
    }
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    final url = Uri.parse("$baseUrl/forgot-password");
    try {
      final response = await http.post(
        url,
        headers: {"Accept": "application/json"},
        body: {"email": email},
      );
      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {"success": true, "message": data["message"]};
      }
      if (response.statusCode == 422) {
        // 🔹 Laravel validation error
        return {
          "success": false,
          "message": data["message"],
          "errors": data["errors"]
        };
      }
      return {"success": false, "message": data["message"]};
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  Future<Map<String, dynamic>> resetPassword(
      String email, String otp, String password, String confirmPassword) async {
    final url = Uri.parse("$baseUrl/reset-password");
    try {
      final response = await http.post(url, headers: {
        "Accept": "application/json"
      }, body: {
        "email": email,
        "otp": otp,
        "password": password,
        "password_confirmation": confirmPassword
      });

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {"success": true, "message": data["message"]};
      }

      if (response.statusCode == 422) {
        return {
          "success": false,
          "message": data["message"] ?? "Validation error",
          "errors": data["errors"] // pass field-level errors
        };
      }

      return {"success": false, "message": data["message"] ?? "Unknown error"};
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  Future<Map<String, dynamic>> verifyOtp(String email, String otp) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/verify-otp"),
        headers: {"Accept": "application/json"},
        body: {"email": email, "otp": otp},
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['token'] != null) {
          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.setString('token', data['token']);
        }

        return {
          "success": true,
          "message": data["message"] ?? "OTP verified",
          "token": data["token"],
          "user": data["user"]
        };
      } else {
        return {"success": false, "message": data["message"] ?? "Invalid OTP"};
      }
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  Future<Map<String, dynamic>> checkOtpExpiration(String email) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/check-otp-expiration"),
        headers: {"Accept": "application/json"},
        body: {"email": email},
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        if (data['expires_at'] != null) {
          DateTime expiry = DateTime.parse(data['expires_at']);
          if (DateTime.now().isAfter(expiry)) {
            return {
              "success": false,
              "message": "OTP has expired. Please request a new one."
            };
          } else {
            return {"success": true, "expires_at": data['expires_at']};
          }
        }
      }

      return {"success": false, "message": "OTP expiration not found"};
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  Future<Map<String, dynamic>> resendOtp(String email) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/resend-otp"),
        headers: {"Accept": "application/json"},
        body: {"email": email},
      );

      final data = jsonDecode(response.body);

      return data;
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  Future<String?> getToken() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    return prefs.getString('token');
  }

  Future<Map<String, dynamic>> register(
    String firstname,
    String lastname,
    String email,
    String password,
    String confirmPassword,
  ) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/register"),
        headers: {"Accept": "application/json"},
        body: {
          'name': "$firstname $lastname",
          "email": email,
          "password": password,
          "password_confirmation": confirmPassword,
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {"success": true, "message": data["message"] ?? "Registered"};
      } else if (response.statusCode == 422) {
        // Laravel validation errors
        return {
          "success": false,
          "message": data["message"] ?? "Validation failed",
          "errors": data["errors"] ?? {}
        };
      } else {
        return {
          "success": false,
          "message": data["message"] ?? "Something went wrong"
        };
      }
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  Future<Map<String, dynamic>> getProfile(String token) async {
    final response = await http.get(
      Uri.parse('$baseUrl/user-data'),
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode == 200) {
      return json.decode(response.body);
    } else {
      throw Exception('Failed to load profile');
    }
  }

  // Update profile
  Future<Map<String, dynamic>> updateProfile({
    required String token,
    required String name,
    required String email,
    String? password,
    File? profilePicture,
    String? company, // <- add this
  }) async {
    var uri = Uri.parse('$baseUrl/user/profile');
    var request = http.MultipartRequest('POST', uri)
      ..headers['Authorization'] = 'Bearer $token'
      ..fields['name'] = name
      ..fields['email'] = email;

    if (password != null && password.isNotEmpty) {
      request.fields['password'] = password;
    }

    if (profilePicture != null) {
      request.files.add(
        await http.MultipartFile.fromPath(
          "profile_picture",
          profilePicture.path,
          filename: profilePicture.path.split('/').last,
        ),
      );
    }

    // Add company only if it exists
    if (company != null && company.isNotEmpty) {
      request.fields['company'] = company;
    }

    final response = await request.send();
    final respStr = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      return json.decode(respStr);
    } else {
      throw Exception('Failed to update profile: $respStr');
    }
  }

  Future<Map<String, dynamic>> logout({MakeupCamProvider? camProvider}) async {
    try {
      final token = await getToken();
      if (token == null) {
        // Still clear camera if provider exists
        if (camProvider != null) await camProvider.clearCameraAndPermissions();
        return {"success": false, "message": "No token found"};
      }

      final url = Uri.parse("$baseUrl/logout");
      final response = await http.post(
        url,
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $token',
        },
      );

      // Clear token from storage
      SharedPreferences prefs = await SharedPreferences.getInstance();
      await prefs.remove('token');

      // Clear camera and permissions
      if (camProvider != null) {
        await camProvider.clearCameraAndPermissions();
      }

      if (response.statusCode == 200) {
        return {"success": true};
      } else {
        return {"success": false, "message": "Logout failed"};
      }
    } catch (e) {
      // Also clear camera in case of error
      if (camProvider != null) await camProvider.clearCameraAndPermissions();
      return {"success": false, "message": "Error: $e"};
    }
  }

  Future<void> submitQuestionnaire(
    String token,
    Map<int, String> answers,
  ) async {
    final url = Uri.parse("$baseUrl/questionnaire/submit");

    // Convert {1: "Oily"} → {"q1": "Oily"} format
    final formattedAnswers = {
      for (var entry in answers.entries) "q${entry.key + 1}": entry.value
    };

    final response = await http.post(
      url,
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
      body: jsonEncode({"answers": formattedAnswers}),
    );

    // print("✅ Response Code: ${response.statusCode}");
    // print("📨 Response Body: ${response.body}");

    if (response.statusCode != 200) {
      throw Exception("Failed to submit questionnaire: ${response.body}");
    }
  }

  Future<Map<String, String>> fetchQuestionnaireAnswers(String token) async {
    final url = Uri.parse("$baseUrl/get/questionnaire");

    final response = await http.get(
      url,
      headers: {
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      },
    );

    if (response.statusCode != 200) {
      throw Exception(
          "Failed to fetch questionnaire answers: ${response.body}");
    }

    final data = jsonDecode(response.body);
    if (data["success"] == true && data["answers"] != null) {
      // Answers are already mapped to real questions from Laravel
      return Map<String, String>.from(data["answers"]);
    }

    return {};
  }

  Future<Map<String, dynamic>> submitSellerRequest({
    required String name,
    required String email,
    required String company,
  }) async {
    final url = Uri.parse("$baseUrl/seller-request");

    try {
      final response = await http.post(
        url,
        headers: {'Accept': 'application/json'},
        body: {
          'name': name,
          'email': email,
          'company': company,
        },
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200 || response.statusCode == 201) {
        return {
          'success': true,
          'message': data['message'] ?? 'Request submitted successfully',
          'user': data['user'],
        };
      }

      if (response.statusCode == 422 && data['errors'] != null) {
        // Validation errors from backend
        return {
          'success': false,
          'message': data['message'] ?? 'Validation failed',
          'errors': data['errors'],
        };
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Something went wrong',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Connection error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> fetchFilteredReviews({
    required String token,
    int? rating,
    int? month,
    int? year,
  }) async {
    final queryParams = {
      if (rating != null) 'rating': rating.toString(),
      if (month != null) 'month': month.toString(),
      if (year != null) 'year': year.toString(),
    };

    final url = Uri.https(
      'rgptechsolution.net',
      '/monar_api/public/api/dashboard-totals',
      queryParams,
    );

    final response = await http.get(
      url,
      headers: {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
      },
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to filter reviews: ${response.statusCode}');
    }
  }
}
