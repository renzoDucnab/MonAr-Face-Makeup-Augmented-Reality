import 'dart:convert';
import 'package:http/http.dart' as http;

class UserService {
  final String baseUrl = "https://rgptechsolution.net/monar_api/public/api";
  final String token;

  UserService({required this.token});

  Map<String, String> get headers => {
        "Accept": "application/json",
        "Authorization": "Bearer $token",
        "Content-Type": "application/json",
      };

  /// 📌 Get all users (paginated)
  Future<Map<String, dynamic>> fetchUsers({
    int page = 1,
    String search = "",
  }) async {
    try {
      final queryParameters = {
        'page': page.toString(),
        if (search.isNotEmpty) 'search': search,
      };

      final uri =
          Uri.parse("$baseUrl/users").replace(queryParameters: queryParameters);

      final response = await http.get(uri, headers: headers);
      final data = jsonDecode(response.body);

      if (response.statusCode == 200 && data["success"] == true) {
        final pagination = data["data"];
        return {
          "success": true,
          "data": List<Map<String, dynamic>>.from(pagination["data"]),
          "current_page": pagination["current_page"] ?? 1,
          "total_pages": pagination["last_page"] ?? 1,
          "total": pagination["total"] ?? 0,
        };
      }

      return {
        "success": false,
        "message": data["message"]?.toString() ?? "Failed to load"
      };
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// 📌 Add a new user
  Future<Map<String, dynamic>> addUser({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final body = {
        "name": name,
        "email": email,
        "password": password,
      };

      final response = await http.post(
        Uri.parse("$baseUrl/users"),
        headers: headers,
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 201) {
        return {"success": true, "data": data};
      }

      return {
        "success": false,
        "message": data["message"]?.toString() ?? "Failed to add user"
      };
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// 📌 Update existing user
  Future<Map<String, dynamic>> updateUser({
    required int id,
    required String name,
    required String email,
    String? password,
  }) async {
    try {
      final body = {
        "name": name,
        "email": email,
        if (password != null && password.isNotEmpty) "password": password,
      };

      final response = await http.put(
        Uri.parse("$baseUrl/users/$id"),
        headers: headers,
        body: jsonEncode(body),
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {"success": true, "data": data};
      }

      return {
        "success": false,
        "message": data["message"]?.toString() ?? "Failed to update user"
      };
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// 📌 Delete a user
  Future<Map<String, dynamic>> deleteUser(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/users/$id"),
        headers: headers,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {"success": true, "message": data["message"]?.toString()};
      }

      return {
        "success": false,
        "message": data["message"]?.toString() ?? "Failed to delete user"
      };
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  /// 📌 Get a single user
  Future<Map<String, dynamic>> getUser(int id) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/users/$id"),
        headers: headers,
      );

      final data = jsonDecode(response.body);

      if (response.statusCode == 200) {
        return {"success": true, "data": data};
      }

      return {
        "success": false,
        "message": data["message"]?.toString() ?? "User not found"
      };
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }
}
