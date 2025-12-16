// lib/services/categories_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;

class CategoriesService {
  final String baseUrl =
      "https://rgptechsolution.net/monar_api/public/api"; // your API base
  final String token;

  CategoriesService({required this.token});

  Map<String, String> get _headers => {
        "Content-Type": "application/json",
        "Authorization": "Bearer $token",
      };

  // Fetch all categories
  Future<Map<String, dynamic>> fetchCategories({int page = 1}) async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/categories?page=$page"),
        headers: _headers,
      );

      // Decode response body
      final data = jsonDecode(response.body);
      return {"success": data["success"] ?? false, "data": data["data"] ?? {}};
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }

  // Add category
  Future<Map<String, dynamic>> addCategory({required String name}) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/categories"),
        headers: _headers,
        body: jsonEncode({"name": name}),
      );

      if (response.statusCode == 201) {
        final responseData = jsonDecode(response.body);
        return {"success": true, "data": responseData};
      } else {
        final responseData = jsonDecode(response.body);
        return {
          "success": false,
          "message": responseData["message"] ?? "Failed to add category"
        };
      }
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

// Update category
  Future<Map<String, dynamic>> updateCategory(
      {required int id, required String name}) async {
    try {
      final response = await http.put(
        Uri.parse("$baseUrl/categories/$id"),
        headers: _headers,
        body: jsonEncode({"name": name}),
      );

      if (response.statusCode == 200) {
        final responseData = jsonDecode(response.body);
        return {"success": true, "data": responseData};
      } else {
        final responseData = jsonDecode(response.body);
        return {
          "success": false,
          "message": responseData["message"] ?? "Failed to update category"
        };
      }
    } catch (e) {
      return {"success": false, "message": "Error: $e"};
    }
  }

  // Delete category
  Future<Map<String, dynamic>> deleteCategory(int id) async {
    try {
      final response = await http.delete(
        Uri.parse("$baseUrl/categories/$id"),
        headers: _headers,
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {"success": false, "message": e.toString()};
    }
  }
}
